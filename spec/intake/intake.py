"""Reference processor for the Halaqa Objective Intake draft."""

import argparse
from collections import defaultdict
import hashlib
import json
from pathlib import Path
import re
import sys


STANDARD = "halaqa.objective-intake/0.1"
STANDARD_FILE = Path(__file__).resolve().parents[2] / "public/standards/objective-intake-0.1.md"
IDS = re.compile(r"[a-z0-9][a-z0-9._-]*")
SCOPE_FIELDS = (
    "circle", "charter", "profile", "profile_revision", "actor",
    "action", "object", "purpose", "phase",
)
ROLES = ("guards", "informs", "requires-review")
RULINGS = ("W", "N", "M", "K", "H")
VERDICTS = ("preserves", "nullifies")
CONSTRAINTS = {"normative": ("rulings", RULINGS), "validity": ("verdicts", VERDICTS)}
KINDS = ("context", "objective", "concern", "rule", "unresolved")


class InvalidIntake(ValueError):
    pass


def fail(where, message):
    raise InvalidIntake(f"{where}: {message}")


def unique_object(pairs):
    fields = {}
    for key, value in pairs:
        if key in fields:
            fail("JSON", f"duplicate member {key!r}")
        fields[key] = value
    return fields


def reject_number(value):
    fail("JSON", f"numbers are outside the format ({value})")


def check_unicode(value):
    if isinstance(value, str):
        if any(0xD800 <= ord(char) <= 0xDFFF for char in value):
            fail("JSON", "unpaired Unicode surrogate")
    elif isinstance(value, list):
        for item in value:
            check_unicode(item)
    elif isinstance(value, dict):
        for key, item in value.items():
            check_unicode(key)
            check_unicode(item)


def load_json(path):
    value = json.loads(
        path.read_bytes().decode("utf-8"),
        object_pairs_hook=unique_object,
        parse_int=reject_number,
        parse_float=reject_number,
        parse_constant=reject_number,
    )
    check_unicode(value)
    return value


def canonical(value):
    return json.dumps(value, sort_keys=True, ensure_ascii=False, separators=(",", ":")).encode("utf-8")


def sha256(data):
    return hashlib.sha256(data).hexdigest()


def digest(value):
    return sha256(canonical(value))


def fields(value, expected, where):
    if not isinstance(value, dict) or set(value) != set(expected):
        fail(where, f"expected exactly {', '.join(expected)}")


def array(value, where, *, nonempty=False):
    if not isinstance(value, list) or (nonempty and not value):
        fail(where, "expected a nonempty array" if nonempty else "expected an array")
    return value


def identifier(value, where):
    if not isinstance(value, str) or not IDS.fullmatch(value):
        fail(where, "invalid ID")
    return value


def label(value, choices, where):
    if value not in choices:
        fail(where, f"expected one of {', '.join(choices)}")
    return value


def text(value, where):
    if not isinstance(value, str) or not value.strip():
        fail(where, "expected nonblank text")
    return value


def distinct(values, where):
    if len(set(values)) != len(values):
        fail(where, "duplicate values")
    return values


def ids(value, where, *, nonempty=False):
    return sorted(distinct(
        [identifier(item, where) for item in array(value, where, nonempty=nonempty)], where,
    ))


def catalogues(data):
    fields(data, ("profiles",), "profile catalogue")
    profiles = {}
    for entry in array(data["profiles"], "profiles"):
        fields(entry, ("id", "revision", "premises"), "profile")
        key = (identifier(entry["id"], "profile.id"), identifier(entry["revision"], "profile.revision"))
        if key in profiles:
            fail("profiles", f"duplicate profile revision {key}")
        profiles[key] = set(ids(entry["premises"], "profile.premises"))
    return profiles


def source_documents(bundle, *, annotated):
    fields(bundle, ("standard", "documents"), "bundle")
    label(bundle["standard"], (STANDARD,), "standard")
    document_ids, clause_ids = set(), set()
    for document in array(bundle["documents"], "documents", nonempty=True):
        fields(document, ("id", "revision", "clauses"), "document")
        document_id = identifier(document["id"], "document.id")
        identifier(document["revision"], "document.revision")
        if document_id in document_ids:
            fail(document_id, "duplicate document")
        document_ids.add(document_id)
        for clause in array(document["clauses"], f"{document_id}.clauses", nonempty=True):
            clause_fields = ("id", "text", "kind", "mapping") if annotated else ("id", "text")
            fields(clause, clause_fields, document_id)
            clause_id = identifier(clause["id"], "clause.id")
            if clause_id in clause_ids:
                fail(clause_id, "duplicate clause")
            clause_ids.add(clause_id)
            text(clause["text"], clause_id)
            if annotated:
                label(clause["kind"], KINDS, clause_id)
    return clause_ids


def source_document(document):
    return {
        "id": document["id"],
        "revision": document["revision"],
        "clauses": [{"id": c["id"], "text": c["text"]} for c in document["clauses"]],
    }


def combine(bundle, sidecar):
    clause_ids = source_documents(bundle, annotated=False)
    fields(sidecar, ("standard", "source_bundle_sha256", "mappings"), "sidecar")
    label(sidecar["standard"], (STANDARD,), "sidecar.standard")
    if sidecar["source_bundle_sha256"] != digest(bundle):
        fail("sidecar", "source digest mismatch")
    mappings = sidecar["mappings"]
    if not isinstance(mappings, dict) or set(mappings) != clause_ids:
        fail("sidecar", "expected exactly one mapping per clause")
    for clause_id, mapping in mappings.items():
        fields(mapping, ("kind", "mapping"), clause_id)
    return {
        "standard": STANDARD,
        "documents": [
            {**doc, "clauses": [{**c, **mappings[c["id"]]} for c in doc["clauses"]]}
            for doc in bundle["documents"]
        ],
    }


def normalize_deontic(value, premises, record_id):
    where = f"{record_id}.deontic"
    if not isinstance(value, dict):
        fail(where, "expected an object")
    plane = label(value.get("plane"), ("authorization", *CONSTRAINTS), where)
    keys = ("plane", "conditions", "impediments")
    constraint = CONSTRAINTS.get(plane)
    fields(value, (*keys, constraint[0]) if constraint else keys, where)
    conditions = ids(value["conditions"], where)
    impediments = ids(value["impediments"], where)
    if set(conditions) & set(impediments):
        fail(where, "a premise occurs as both a condition and an impediment")
    if missing := (set(conditions) | set(impediments)) - premises:
        fail(where, f"unknown premise IDs {sorted(missing)}")
    normalized = {"plane": plane, "conditions": conditions, "impediments": impediments}
    if constraint:
        field, universe = constraint
        selected = distinct([
            label(item, universe, where) for item in array(value[field], where, nonempty=True)
        ], where)
        normalized[field] = [item for item in universe if item in selected]
    elif not conditions and not impediments:
        fail(where, "authorization requires at least one premise")
    return normalized


def at_context(records, kind, ref, context, record_id):
    identifier(ref, record_id)
    target = records[kind].get(ref)
    if target is None or target["context"] != context:
        fail(record_id, f"invalid {kind} reference {ref!r} in context {context!r}")
    return target


def normalize(records, profiles):
    contexts = records["context"]
    scope_keys = set()
    for record_id, entry in contexts.items():
        scope = entry["mapping"]
        fields(scope, SCOPE_FIELDS, record_id)
        key = tuple(identifier(scope[field], record_id) for field in SCOPE_FIELDS)
        if key in scope_keys:
            fail(record_id, "aliased context")
        if (scope["profile"], scope["profile_revision"]) not in profiles:
            fail(record_id, "unknown profile revision")
        scope_keys.add(key)
        contexts[record_id] = {**scope, "source": entry["source"]}

    expected = {
        "objective": ("context", "aim", "criterion"),
        "concern": ("context", "affected", "risk", "exposure", "objectives", "role"),
        "rule": ("context", "objectives", "links", "principle", "authority_refs", "deontic"),
    }
    for kind in ("objective", "concern", "rule"):
        for record_id, entry in records[kind].items():
            mapping = entry["mapping"]
            fields(mapping, expected[kind], record_id)
            context = identifier(mapping["context"], record_id)
            if context not in contexts:
                fail(record_id, f"unknown context {context!r}")
            scope = contexts[context]
            if kind == "objective":
                text(mapping["aim"], record_id)
                text(mapping["criterion"], record_id)
            else:
                objectives = ids(mapping["objectives"], record_id, nonempty=True)
                for objective_id in objectives:
                    at_context(records, "objective", objective_id, context, record_id)
                mapping = {**mapping, "objectives": objectives}
                if kind == "concern":
                    identifier(mapping["affected"], record_id)
                    text(mapping["risk"], record_id)
                    label(mapping["exposure"], ("action", "omission", "either"), record_id)
                    label(mapping["role"], ROLES, record_id)
                else:
                    mapping = normalize_rule(record_id, mapping, records, profiles, scope)
            records[kind][record_id] = {**mapping, "source": entry["source"]}


def normalize_rule(record_id, mapping, records, profiles, scope):
    objectives = set(mapping["objectives"])
    covered, seen = set(), set()
    for link in array(mapping["links"], record_id, nonempty=True):
        fields(link, ("concern", "role"), record_id)
        concern_id = identifier(link["concern"], record_id)
        concern = at_context(records, "concern", concern_id, mapping["context"], record_id)
        if concern_id in seen or link["role"] != concern["role"]:
            fail(record_id, "duplicate concern link or changed role")
        seen.add(concern_id)
        related = objectives & set(concern["objectives"])
        if not related:
            fail(record_id, f"unrelated concern {concern_id!r}")
        covered.update(related)
    if uncovered := objectives - covered:
        fail(record_id, f"uncovered objectives {sorted(uncovered)}")
    text(mapping["principle"], record_id)
    premises = profiles[scope["profile"], scope["profile_revision"]]
    return {
        **mapping,
        "links": sorted(mapping["links"], key=lambda link: link["concern"]),
        "authority_refs": ids(mapping["authority_refs"], record_id),
        "deontic": normalize_deontic(mapping["deontic"], premises, record_id),
    }


def review_queue(records):
    queue = []

    def add(case, key, question, ids_and_sources):
        queue.append({
            "id": f"doc-intake:{case}:{key}",
            "domain": "document-intake",
            "kind": "source" if case == "unmapped" else "formalization",
            "case": case,
            "records": [record_id for record_id, _ in ids_and_sources],
            "question": question,
            "status": "open",
            "evidence": [source for _, source in ids_and_sources],
            "decision": None,
        })

    for rid, entry in records["unresolved"].items():
        fields(entry["mapping"], ("question",), rid)
        add("unmapped", rid, text(entry["mapping"]["question"], rid), [(rid, entry["source"])])

    groups = defaultdict(list)
    for rid, rule in records["rule"].items():
        source = [(rid, rule["source"])]
        if not rule["authority_refs"]:
            add("authority", rid, f"Which competent authority can adopt {rid}?", source)
        pending = [link["concern"] for link in rule["links"] if link["role"] == "requires-review"]
        if pending:
            concern_sources = [(cid, records["concern"][cid]["source"]) for cid in pending]
            add("concern", rid, f"How should {rid} resolve {', '.join(pending)}?",
                sorted([*source, *concern_sources]))
        deontic = rule["deontic"]
        if deontic["plane"] in CONSTRAINTS:
            key = (deontic["plane"], rule["context"], tuple(deontic["conditions"]),
                   tuple(deontic["impediments"]))
            groups[key].append(rid)

    for (plane, _, _, _), group in groups.items():
        rules = records["rule"]
        field, universe = CONSTRAINTS[plane]
        common = set(universe).intersection(*(rules[rid]["deontic"][field] for rid in group))
        if not common:
            group.sort()
            add(f"{plane}-conflict", digest(group),
                "How should the circle resolve these incompatible proposals for the same scope and guards?",
                [(rid, rules[rid]["source"]) for rid in group])
    return sorted(queue, key=lambda item: item["id"])


def prepare(bundle, profile_data):
    source_documents(bundle, annotated=True)
    profiles = catalogues(profile_data)
    records = {kind: {} for kind in KINDS}
    documents = {}
    for document in bundle["documents"]:
        doc_id = document["id"]
        manifest = {
            "document": doc_id,
            "revision": document["revision"],
            "document_sha256": digest(source_document(document)),
        }
        documents[doc_id] = manifest
        for clause in document["clauses"]:
            clause_id = clause["id"]
            records[clause["kind"]][clause_id] = {
                "mapping": clause["mapping"],
                "source": {
                    **manifest, "clause": clause_id, "text_sha256": sha256(clause["text"].encode("utf-8"))
                },
            }
    normalize(records, profiles)
    candidate = {
        "standard": STANDARD,
        "standard_sha256": sha256(STANDARD_FILE.read_bytes()),
        "state": "candidate",
        "bundle_sha256": digest(bundle),
        "documents": documents,
        "contexts": records["context"],
        "objectives": records["objective"],
        "concerns": records["concern"],
        "rules": records["rule"],
        "review_queue": review_queue(records),
    }
    return {**candidate, "candidate_sha256": digest(candidate)}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path)
    parser.add_argument("--profiles", required=True, type=Path)
    parser.add_argument("--annotations", type=Path)
    args = parser.parse_args()
    try:
        bundle = load_json(args.bundle)
        if args.annotations:
            bundle = combine(bundle, load_json(args.annotations))
        candidate = prepare(bundle, load_json(args.profiles))
    except (ValueError, OSError, RecursionError) as error:
        parser.exit(2, f"intake: {error}\n")
    sys.stdout.buffer.write(canonical(candidate))


if __name__ == "__main__":
    main()
