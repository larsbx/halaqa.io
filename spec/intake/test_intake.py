"""Input conformance and finite Lean fixture correspondence."""

from copy import deepcopy
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest

import intake


FIXTURES = Path(__file__).with_name("fixtures")
BUNDLE = FIXTURES / "school-wudu.json"
PROFILES = FIXTURES / "profiles.json"


class IntakeTests(unittest.TestCase):
    def setUp(self):
        self.bundle = intake.load_json(BUNDLE)
        self.profiles = intake.load_json(PROFILES)

    def candidate(self):
        return intake.prepare(self.bundle, self.profiles)

    def clause(self, clause_id):
        return next(clause for doc in self.bundle["documents"] for clause in doc["clauses"]
                    if clause["id"] == clause_id)

    def test_scoped_rules_and_unresolved_count(self):
        candidate = self.candidate()
        school = candidate["rules"]["send-reminder"]
        self.assertEqual(school["deontic"], {
            "plane": "authorization", "conditions": ["grant-recorded", "scheduled"],
            "impediments": ["withdrawal-in-force"],
        })
        self.assertEqual(school["links"], [
            {"concern": "contact-after-withdrawal", "role": "guards"},
            {"concern": "missed-support", "role": "informs"},
        ])
        wudu = candidate["rules"]["touch-with-shahwa"]
        self.assertEqual(wudu["deontic"]["plane"], "validity")
        self.assertEqual(wudu["deontic"]["conditions"], ["concurrent-shahwa", "touch"])
        self.assertEqual(wudu["deontic"]["verdicts"], ["nullifies"])
        self.assertEqual({item["records"][0] for item in candidate["review_queue"]}, {
            "school-live-authority", "intent-without-pleasure", "pleasure-without-intent",
        })
        self.assertTrue(all(item["decision"] is None for item in candidate["review_queue"]))

    def test_provenance_covers_every_clause_and_exact_draft(self):
        candidate = self.candidate()
        self.assertEqual(candidate["state"], "candidate")
        self.assertEqual(candidate["standard_sha256"], intake.sha256(intake.STANDARD_FILE.read_bytes()))
        self.assertEqual(candidate["bundle_sha256"], intake.digest(self.bundle))
        self.assertEqual(intake.digest({k: v for k, v in candidate.items() if k != "candidate_sha256"}),
                         candidate["candidate_sha256"])
        references = {
            row["source"]["clause"]: row["source"]
            for group in ("contexts", "objectives", "concerns", "rules")
            for row in candidate[group].values()
        }
        references.update({
            source["clause"]: source for item in candidate["review_queue"] for source in item["evidence"]
        })
        expected = {}
        for doc in self.bundle["documents"]:
            manifest = candidate["documents"][doc["id"]]
            self.assertEqual(manifest["document_sha256"], intake.digest(intake.source_document(doc)))
            for clause in doc["clauses"]:
                expected[clause["id"]] = {
                    **manifest, "clause": clause["id"],
                    "text_sha256": intake.sha256(clause["text"].encode("utf-8")),
                }
        self.assertEqual(references, expected)

    def test_sidecar_round_trip_and_stale_rejection(self):
        source = {
            "standard": intake.STANDARD,
            "documents": [intake.source_document(doc) for doc in self.bundle["documents"]],
        }
        mappings = {
            c["id"]: {key: c[key] for key in ("kind", "mapping")}
            for doc in self.bundle["documents"] for c in doc["clauses"]
        }
        sidecar = {"standard": intake.STANDARD, "source_bundle_sha256": intake.digest(source),
                   "mappings": mappings}
        self.assertEqual(intake.combine(source, sidecar), self.bundle)
        self.assertEqual(intake.prepare(intake.combine(source, sidecar), self.profiles), self.candidate())
        clone = deepcopy(sidecar)
        del clone["mappings"]["send-reminder"]
        with self.assertRaisesRegex(intake.InvalidIntake, "one mapping per clause"):
            intake.combine(source, clone)
        source["documents"][0]["clauses"][0]["text"] += " "
        with self.assertRaisesRegex(intake.InvalidIntake, "source digest mismatch"):
            intake.combine(source, sidecar)

    def test_review_id_stable_but_adjudication_digest_changes(self):
        first = self.candidate()
        self.clause("school-live-authority")["mapping"]["question"] += " Specify the clock."
        second = self.candidate()
        self.assertEqual(first["documents"], second["documents"])
        self.assertEqual([item["id"] for item in first["review_queue"]],
                         [item["id"] for item in second["review_queue"]])
        self.assertNotEqual(first["candidate_sha256"], second["candidate_sha256"])

    def test_role_downgrade_and_uncovered_objective_rejected(self):
        links = self.clause("send-reminder")["mapping"]["links"]
        links[1]["role"] = "informs"
        with self.assertRaisesRegex(intake.InvalidIntake, "changed role"):
            self.candidate()
        links.pop()
        with self.assertRaisesRegex(intake.InvalidIntake, "uncovered objectives"):
            self.candidate()

    def test_context_cannot_borrow_an_objective(self):
        self.clause("send-reminder")["mapping"]["objectives"].append("keep-observations-distinct")
        with self.assertRaisesRegex(intake.InvalidIntake, "invalid objective reference"):
            self.candidate()

    def test_aliased_context_and_unknown_profile_rejected(self):
        context = deepcopy(self.clause("school-delivery"))
        context["id"] = "school-alias"
        self.bundle["documents"][0]["clauses"].append(context)
        with self.assertRaisesRegex(intake.InvalidIntake, "aliased context"):
            self.candidate()
        context["mapping"]["profile_revision"] = "unknown"
        with self.assertRaisesRegex(intake.InvalidIntake, "unknown profile revision"):
            self.candidate()

    def test_guard_signs_and_profile_membership(self):
        deontic = self.clause("send-reminder")["mapping"]["deontic"]
        deontic["conditions"].append("withdrawal-in-force")
        with self.assertRaisesRegex(intake.InvalidIntake, "both a condition and an impediment"):
            self.candidate()
        deontic["conditions"][-1] = "concurrent-shahwa"
        with self.assertRaisesRegex(intake.InvalidIntake, "unknown premise"):
            self.candidate()
        deontic["conditions"] = []
        deontic["impediments"] = []
        with self.assertRaisesRegex(intake.InvalidIntake, "requires at least one premise"):
            self.candidate()

    def test_answer_planes_have_distinct_payloads(self):
        mapping = self.clause("touch-with-shahwa")["mapping"]["deontic"]
        mapping["rulings"] = ["M"]
        with self.assertRaisesRegex(intake.InvalidIntake, "expected exactly"):
            self.candidate()
        del mapping["rulings"]
        mapping["verdicts"] = ["H"]
        with self.assertRaisesRegex(intake.InvalidIntake, "preserves, nullifies"):
            self.candidate()

    def test_identical_guard_validity_conflict_names_both_clauses(self):
        counter = deepcopy(self.clause("touch-with-shahwa"))
        counter["id"] = "counterproposal"
        counter["mapping"]["deontic"]["conditions"].reverse()
        counter["mapping"]["deontic"]["verdicts"] = ["preserves"]
        self.bundle["documents"][1]["clauses"].append(counter)
        conflicts = [item for item in self.candidate()["review_queue"] if item["case"] == "validity-conflict"]
        self.assertEqual(len(conflicts), 1)
        records = ["counterproposal", "touch-with-shahwa"]
        self.assertEqual(conflicts[0]["id"], f"doc-intake:validity-conflict:{intake.digest(records)}")
        self.assertEqual(conflicts[0]["records"], records)
        self.assertEqual([source["clause"] for source in conflicts[0]["evidence"]], records)
        counter["mapping"]["deontic"]["conditions"].append("intent")
        self.assertFalse(any(item["case"] == "validity-conflict" for item in self.candidate()["review_queue"]))

    def test_pairwise_compatible_normative_group_can_conflict(self):
        for i, rulings in enumerate((["W", "N"], ["N", "M"], ["W", "M"])):
            rule = deepcopy(self.clause("touch-with-shahwa"))
            rule["id"] = f"hypothetical-{i}"
            rule["mapping"]["deontic"] = {
                "plane": "normative", "conditions": [], "impediments": [], "rulings": rulings,
            }
            self.bundle["documents"][1]["clauses"].append(rule)
        conflict, = [item for item in self.candidate()["review_queue"] if item["case"] == "normative-conflict"]
        self.assertEqual(conflict["records"], ["hypothetical-0", "hypothetical-1", "hypothetical-2"])

    def test_same_looking_rule_in_distinct_profile_not_grouped(self):
        context = deepcopy(self.clause("wudu-assessment"))
        context["id"] = "wudu-assessment-rev2"
        context["mapping"]["profile_revision"] = "2"
        self.profiles["profiles"].append({**deepcopy(self.profiles["profiles"][1]), "revision": "2"})
        wudu = self.bundle["documents"][1]["clauses"]
        wudu.append(context)
        for rid in ("assess-touch", "keep-observations-distinct", "conflation", "touch-with-shahwa"):
            record = deepcopy(self.clause(rid))
            record["id"] += "-rev2"
            mapping = record["mapping"]
            mapping["context"] = context["id"]
            if "objectives" in mapping:
                mapping["objectives"] = [oid + "-rev2" for oid in mapping["objectives"]]
            if "links" in mapping:
                mapping["links"][0]["concern"] += "-rev2"
                mapping["deontic"]["verdicts"] = ["preserves"]
            wudu.append(record)
        self.assertFalse(any(item["case"] == "validity-conflict" for item in self.candidate()["review_queue"]))

    def test_authority_and_concern_reviews_route_to_named_records(self):
        mapping = self.clause("send-reminder")["mapping"]
        mapping["authority_refs"] = []
        self.clause("missed-support")["mapping"]["role"] = "requires-review"
        mapping["links"][0]["role"] = "requires-review"
        items = {item["id"]: item for item in self.candidate()["review_queue"]}
        self.assertEqual(items["doc-intake:authority:send-reminder"]["records"], ["send-reminder"])
        self.assertEqual(items["doc-intake:concern:send-reminder"]["records"],
                         ["missed-support", "send-reminder"])

    def test_wire_failures_emit_no_candidate(self):
        with TemporaryDirectory() as directory:
            path = Path(directory) / "mutant.json"
            for contents in ('{"documents":[],"documents":[]}', '{"bad":"\\ud800"}', '{"unknown":1}'):
                with self.subTest(contents=contents):
                    path.write_text(contents)
                    run = subprocess.run(
                        [sys.executable, str(Path(intake.__file__)), str(path), "--profiles", str(PROFILES)],
                        capture_output=True, check=False,
                    )
                    self.assertEqual(run.returncode, 2)
                    self.assertEqual(run.stdout, b"")
                    self.assertIn(b"intake:", run.stderr)

    def test_cli_emits_the_canonical_candidate_bytes(self):
        run = subprocess.run(
            [sys.executable, str(Path(intake.__file__)), str(BUNDLE), "--profiles", str(PROFILES)],
            capture_output=True, check=True,
        )
        self.assertEqual(run.stdout, intake.canonical(self.candidate()))


def compare_lean_cases():
    import json

    candidate = intake.prepare(intake.load_json(BUNDLE), intake.load_json(PROFILES))
    expected = []
    for rule in candidate["rules"].values():
        scope = candidate["contexts"][rule["context"]]
        expected.append({
            **{key: rule["source"][key] for key in ("document", "revision", "clause")},
            "scope": {key: scope[key] for key in intake.SCOPE_FIELDS},
            **{key: rule[key] for key in ("objectives", "links", "authority_refs", "deontic")},
        })
    actual = json.load(sys.stdin)
    order = lambda row: row["clause"]
    unittest.TestCase().assertEqual(sorted(actual, key=order), sorted(expected, key=order))
    print(f"{len(expected)} intake rule projections match Lean")


if __name__ == "__main__":
    if sys.argv[1:] == ["--lean-cases"]:
        compare_lean_cases()
    else:
        unittest.main()
