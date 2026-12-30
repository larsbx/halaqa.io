"""Offline web report experiment. No key lookup, review, admission or effects."""
from __future__ import annotations

import hashlib
import json
from pathlib import Path
import re
import struct
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "federation"))
import halaqa_federation_draft as frame
import halaqa_federation_signed_draft as delivery

Refused = frame.Refused
SCHEMA = "halaqa-web-signed-report/draft-1"
ID = b"halaqa.web.report-id/draft-1\0"
SIGN = b"halaqa.web.report-signature/draft-1\0"
SCOPE = ("author", "site", "halaqa_id", "charter_hash", "epoch")
HEX = re.compile("[0-9a-f]{64}")
# Intentionally narrow. No ports, aliases, userinfo, arbitrary paths or URL fetch.
LABEL = r"[a-z](?:[a-z0-9-]{0,61}[a-z0-9])?"
SITE = re.compile(r"https://" + LABEL + r"(?:\." + LABEL + r")+/")
PAGE = re.compile(r"(?:[a-z0-9-]+\.html)?#claim-[a-z0-9-]+")
CITE = re.compile(r"https://github\.com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+/"
                  r"blob/[0-9a-f]{40}/formal/[A-Za-z0-9_]+\.lean#L[1-9][0-9]*")


def require(ok, code):
    if not ok:
        raise Refused(code)


def fields(obj, names, code="fields"):
    require(type(obj) is dict and obj.keys() == set(names.split()), code)


def number(x):
    return type(x) is int and 0 <= x <= frame.MAX_EPOCH


def matches(pattern, value):
    return type(value) is str and pattern.fullmatch(value) is not None


def compact(obj, *, sort=True):
    return json.dumps(obj, ensure_ascii=False, separators=(",", ":"),
                      sort_keys=sort, allow_nan=False).encode("utf-8")


def digest(data):
    return "sha256:" + hashlib.sha256(data).hexdigest()


def block(data):
    return struct.pack(">I", len(data)) + data


def report_id(body):
    return digest(ID + block(compact(body)))


def transcript(body, kid):
    return SIGN + block(kid.encode("ascii")) + block(report_id(body).encode("ascii")) + block(compact(body))


def parse(wire):
    require(type(wire) is bytes and 1 <= len(wire) <= frame.MAX_PAYLOAD, "size")
    frame._depth(wire)
    try:
        obj = json.loads(wire.decode("utf-8"), object_pairs_hook=frame._object,
                         parse_constant=frame._constant, parse_float=frame._constant)
        require(compact(obj) == wire, "noncanonical")
    except Refused:
        raise
    except (ValueError, UnicodeError, RecursionError):
        raise Refused("invalid_json") from None
    return obj


def ordered(obj, names):
    fields(obj, names, "content_fields")
    return {k: obj[k] for k in names.split()}


def check_content(row, site):
    """Reconstruct the two W2 identities in the original JS insertion order."""
    fields(row, "id claimId claim source evidence", "content_fields")
    c = row["claim"]
    require(type(c) is dict, "claim")
    claim = ordered(c, "scope topic question statement" if "topic" in c else "scope statement")
    require(all(type(s) is str and s.strip(" \t\r\n") for s in claim.values()), "claim")
    source = ordered(row["source"], "url sha256 language")
    url = source["url"]
    require(type(url) is str and url.startswith(site) and PAGE.fullmatch(url[len(site):])
            and matches(HEX, source["sha256"]) and source["language"] == "en", "source")
    items = row["evidence"]
    require(type(items) is list and 1 <= len(items) <= 8, "evidence")
    evidence = []
    for item in items:
        e = ordered(item, "kind declaration url sha256")
        require(e["kind"] == "lean-model-source" and matches(frame.TOKEN, e["declaration"])
                and matches(CITE, e["url"]) and matches(HEX, e["sha256"]), "evidence")
        evidence.append(e)
    cid = digest(compact(claim, sort=False))
    require(row["claimId"] == cid, "claim_id")
    w2 = dict(claimId=cid, claim=claim, source=source, evidence=evidence)
    require(row["id"] == digest(compact(w2, sort=False)), "w2_id")


def scope(s):
    require(type(s) is dict and all(matches(frame.TOKEN, s[k]) for k in ("author", "halaqa_id"))
            and matches(SITE, s["site"]) and len(s["site"]) <= 255
            and matches(frame.HASH, s["charter_hash"]) and number(s["epoch"]), "scope")
    return tuple(s[k] for k in SCOPE)


def check_copy(wire):
    """Return exact verified bytes and attribution claims, without recognising ownership."""
    env = parse(wire)
    fields(env, "schema body report_id key_id public_key signature")
    require(env["schema"] == SCHEMA, "schema")
    b = env["body"]
    fields(b, "author site halaqa_id charter_hash epoch written_at slot content qualifiers0")
    scope(b)
    require(number(b["written_at"]) and matches(frame.TOKEN, b["slot"]), "body")
    q = b["qualifiers0"]
    require(type(q) is list and len(q) <= 4, "qualifiers")
    for value in q:
        require(1 <= len(delivery._base64(value)) <= 256, "qualifiers")
    check_content(b["content"], b["site"])
    require(env["report_id"] == report_id(b), "report_id")
    public = delivery._base64(env["public_key"], 32)
    kid = digest(public)
    require(env["key_id"] == kid, "key_id")
    signature = delivery._base64(env["signature"], 64)
    signed = transcript(b, kid)
    require(delivery.openssl_verify(public, signed, signature), "invalid_signature")
    return env, signed


def _recognize(env, pin, now):
    """For check_copy output only. One locally resolved TEST pin or none."""
    require(number(now), "clock")
    if pin is None:
        return "unresolved"
    fields(pin, "author site halaqa_id charter_hash epoch public_key pro con revoked "
                "valid_from valid_until checked_at review_by", "policy")
    require(all(type(pin[k]) is bool for k in ("pro", "con", "revoked"))
            and all(number(pin[k]) for k in ("valid_from", "valid_until", "checked_at", "review_by"))
            and pin["valid_from"] < pin["valid_until"] and pin["checked_at"] < pin["review_by"],
            "policy")
    delivery._base64(pin["public_key"], 32)
    b = env["body"]
    if scope(pin) != scope(b):
        return "outOfScope"
    if pin["public_key"] != env["public_key"]:
        return "unresolved"
    if pin["revoked"]:
        return "fails"
    if not (pin["valid_from"] <= b["written_at"] <= now < pin["valid_until"]
            and pin["checked_at"] <= now < pin["review_by"]):
        return "unresolved"
    return {(True, False): "holds", (True, True): "contested",
            (False, False): "unresolved", (False, True): "fails"}[pin["pro"], pin["con"]]


def inspect_copy(wire, pin, now):
    env, signed = check_copy(wire)
    return dict(verdict=delivery.VERDICT, ownership=_recognize(env, pin, now),
                report_id=env["report_id"], copy_id=digest(wire), transcript=signed,
                authority_verified=False, production_receiver=False)


def unwrap(wire, transport_pin):
    """Optional addressed transport. Does not confer publisher recognition."""
    payload = delivery.verify(wire, transport_pin)["payload"]
    msg = frame.decode(delivery._base64(json.loads(wire)["candidate"]))["message"]
    require(msg["kind"] == "proposal", "delivery_kind")
    env, _ = check_copy(payload)
    require(all(msg[k] == env["body"][k] for k in ("halaqa_id", "charter_hash", "epoch")),
            "delivery_scope")
    require(not msg["parents"], "delivery_parents")
    address = block(msg["sender"].encode("ascii")) + block(msg["recipient"].encode("ascii"))
    mid = digest(b"halaqa.web.delivery-id/draft-1\0" + address + block(digest(payload).encode("ascii")))
    require(msg["message_id"] == mid, "delivery_id")
    return payload


def inventory(wires, pin_for, now):
    """Re-evaluate local recognition on a set of signature-valid immutable bytes.
    Never merge peer verdicts. Preserve slot and digest conflicts without winners.
    """
    bodies, slots, copy_bytes = {}, {}, {}
    for wire in set(wires):
        env, _ = check_copy(wire)
        b, rid = env["body"], env["report_id"]
        if _recognize(env, pin_for(scope(b), env["key_id"]), now) != "holds":
            continue
        copy_bytes.setdefault(digest(wire), set()).add((rid, wire))
        bodies.setdefault(rid, set()).add(compact(b))
        slots.setdefault((*scope(b), b["slot"]), set()).add(rid)
    blocked = {rid for rid, values in bodies.items() if len(values) > 1}
    for group in copy_bytes.values():
        if len(group) > 1:
            blocked.update(rid for rid, _ in group)
    for ids in slots.values():
        if len(ids) > 1:
            blocked.update(ids)
    return set(bodies) - blocked, blocked
