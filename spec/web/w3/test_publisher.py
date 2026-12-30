"""Offline W3 controls. Run from the repository with Python 3.10+, Node and OpenSSL."""
import base64
import itertools
import json
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch

import publisher as w

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
decode = base64.b64decode
golden = json.loads((HERE / "vector.json").read_bytes())
cases = json.loads(subprocess.check_output(["node", HERE / "fixtures.mjs", "--cases"]))
copies = {k: decode(v) for k, v in cases["copies"].items()}
wire, pin, now = decode(golden["wire"]), golden["pin"], golden["now"]
env = json.loads(wire)
body = env["body"]


class W3(unittest.TestCase):
    def refuse(self, code, raw, policy=pin, clock=now):
        with self.assertRaisesRegex(w.Refused, "^" + code + "$"):
            w.inspect_copy(raw, policy, clock)

    def test_known_answer_and_false_claim(self):
        self.assertEqual(cases["golden"], golden)
        result = w.inspect_copy(wire, pin, now)
        self.assertEqual(result, dict(verdict=golden["verdict"], ownership="holds",
            report_id=golden["report_id"], copy_id=golden["copy_id"],
            transcript=decode(golden["transcript"]), authority_verified=False,
            production_receiver=False))
        self.assertIn("equals five", body["content"]["claim"]["statement"])

    def test_w2_only(self):
        manifest = json.loads((ROOT / "public/halaqa.json").read_bytes())
        self.assertEqual(manifest["status"], "unsigned-research-draft")
        self.assertEqual(len(manifest["reports"]), 12)
        for row in manifest["reports"]:
            w.check_content(row, manifest["site"])
            self.refuse("fields", w.compact(row))

    def test_signed_fields_and_domains(self):
        self.assertEqual(len(cases["bad"]), 11)
        for name, b64 in cases["bad"].items():
            with self.subTest(name=name):
                self.refuse("invalid_signature", decode(b64))

    def test_canonical_transport(self):
        for raw, code in [
            (wire + b"\n", "noncanonical"), (wire.replace(b'"body"', b'"bo\\u0064y"'), "noncanonical"),
            (b'{"schema":0,' + wire[1:], "duplicate_key"),
            (wire.replace(b'"epoch":4', b'"epoch":4,"epoch":4'), "duplicate_key"),
            (wire.replace(b'"epoch":4', b'"epoch":4.0'), "invalid_json"),
            (wire.replace(b'"epoch":4', b'"epoch":NaN'), "invalid_json"),
            (wire.replace(b'"epoch":4', b'"epoch":-0'), "noncanonical"),
            (b'["\\ud800"]', "invalid_json"), (b'\xff', "invalid_json"),
            (b"[" * 9 + b"]" * 9, "invalid_json"), (b"x" * 4097, "size"), (b"", "size"),
            (w.compact(dict(reversed(list(env.items()))), sort=False), "noncanonical")]:
            with self.subTest(code=code):
                self.refuse(code, raw)

    def test_schema_and_policy_injection(self):
        for extra in ("standards", "admitted", "revoked", "owner", "isnad", "proof", "verified"):
            self.refuse("fields", w.compact(env | {extra: True}))
            self.refuse("fields", w.compact(env | {"body": body | {extra: True}}))
        for change, code in [({"schema": w.delivery.SCHEMA}, "schema"),
                             ({"report_id": "x"}, "report_id"), ({"key_id": "x"}, "key_id"),
                             ({"signature": ""}, "signed_encoding"),
                             ({"signature": env["signature"].rstrip("=")}, "signed_encoding"),
                             ({"public_key": "AAA="}, "signed_encoding")]:
            self.refuse(code, w.compact(env | change))
        self.refuse("fields", w.compact({k: v for k, v in env.items() if k != "signature"}))

    def test_body_limits_and_nested_ids(self):
        row = body["content"]
        for change, code in [
            ({"epoch": True}, "scope"), ({"epoch": 2**53}, "scope"), ({"written_at": -1}, "body"),
            ({"site": "https://example.invalid@other.invalid/"}, "scope"),
            ({"site": "https://other.invalid/"}, "source"),
            ({"qualifiers0": [""]}, "qualifiers"), ({"qualifiers0": ["AA=="]*5}, "qualifiers"),
            ({"qualifiers0": ["AB=="]}, "signed_encoding"),
            ({"content": row | {"claimId": "x"}}, "claim_id"),
            ({"content": row | {"id": "x"}}, "w2_id"),
            ({"content": row | {"claim": row["claim"] | {"scope": "other"}}}, "claim_id"),
            ({"content": row | {"source": row["source"] | {"sha256": "0"*64}}}, "w2_id"),
            ({"content": row | {"evidence": [row["evidence"][0] | {"declaration": "other"}]}}, "w2_id"),
            ({"content": row | {"evidence": []}}, "evidence"),
            ({"content": row | {"standards": []}}, "content_fields")]:
            with self.subTest(code=code):
                self.refuse(code, w.compact(env | {"body": body | change}))

    def test_backend_closed(self):
        for err in [FileNotFoundError(), subprocess.TimeoutExpired("openssl", 5)]:
            with patch.object(w.delivery.subprocess, "run", side_effect=err):
                self.refuse("verification_backend", wire)

    def test_ownership_states(self):
        for p, state in [(None, "unresolved"), (pin | {"pro": False}, "unresolved"),
                         (pin | {"con": True}, "contested"), (pin | {"revoked": True}, "fails"),
                         (pin | {"pro": False, "con": True}, "fails")]:
            result = w.inspect_copy(wire, p, now)
            self.assertEqual(result["ownership"], state)
            self.assertEqual(result["verdict"], w.delivery.VERDICT)
        for k in w.SCOPE:
            other = dict(author="other", site="https://other.invalid/", epoch=5,
                         charter_hash=w.digest(b"other"), halaqa_id="other")
            self.assertEqual(w.inspect_copy(wire, pin | {k: other[k]}, now)["ownership"], "outOfScope")

    def test_time_and_policy(self):
        for change, clock, state in [
            ({}, 1200, "holds"), ({}, 1499, "holds"), ({}, 1500, "unresolved"),
            ({}, 1199, "unresolved"), ({"valid_from": 1101}, now, "unresolved"),
            ({"valid_until": now}, now, "unresolved"), ({"checked_at": 900}, 1099, "unresolved"),
            ({"revoked": True}, 1600, "fails")]:
            self.assertEqual(w.inspect_copy(wire, pin | change, clock)["ownership"], state)
        for change in ({"revoked": 0}, {"pro": 1}, {"checked_at": True}, {"valid_until": 1000},
                       {"con": None}, {"epoch": False}, {"public_key": "x"}):
            self.refuse("scope" if "epoch" in change else "signed_encoding" if "public_key" in change
                        else "policy", wire, pin | change)
        self.refuse("clock", wire, pin, True)

    def test_rotation_does_not_self_authorize(self):
        rotated = copies["rotated"]
        replacement = pin | {"public_key": json.loads(rotated)["public_key"]}
        self.assertNotEqual(rotated, wire)
        for raw, p, status in [(rotated, pin, "unresolved"), (rotated, replacement, "holds"),
                               (wire, replacement, "unresolved")]:
            result = w.inspect_copy(raw, p, now)
            self.assertEqual(result["report_id"], golden["report_id"])
            self.assertEqual(result["ownership"], status)

    def test_distinct_identity_layers(self):
        def ids(k):
            e = json.loads(copies[k])
            r = e["body"]["content"]
            return r["claimId"], r["id"], e["report_id"], w.digest(copies[k])
        for k, same in [("rotated", 3), ("fork", 1), ("revision", 1),
                        ("otherClaim", 0), ("unqualified", 2)]:
            self.assertEqual([a == b for a, b in zip(ids("original"), ids(k))],
                             [i < same for i in range(4)])

    def test_inner_and_outer_authentication(self):
        def unwrap(name, **overrides):
            d = cases["deliveries"][name]
            return w.unwrap(decode(d["wire"]), d["policy"] | overrides)
        self.assertEqual(unwrap("a"), wire)
        self.assertEqual(unwrap("b"), wire)
        def message(name):
            outer = json.loads(decode(cases["deliveries"][name]["wire"]))
            return json.loads(decode(outer["candidate"]))
        self.assertNotEqual(message("a")["message_id"], message("b")["message_id"])
        self.assertEqual(message("a")["payload_hash"], message("b")["payload_hash"])
        for name, overrides, code in [
            ("invalid", {}, "invalid_signature"), ("public", {}, "delivery_kind"),
            ("parents", {}, "delivery_parents"),
            ("epoch", {}, "delivery_scope"), ("id", {}, "delivery_id"),
            ("a", {"recipient": "b"}, "test_context"), ("a", {"now": 1400}, "test_expiry"),
            ("a", {"revoked": True}, "test_key_revoked")]:
            with self.assertRaisesRegex(w.Refused, "^" + code + "$"):
                unwrap(name, **overrides)
        self.assertEqual(w.inspect_copy(wire, pin, 1400)["ownership"], "holds")

    def test_restart_replays_bytes_without_trusting_cached_ownership(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "copy"
            self.assertEqual(w.inspect_copy(wire, pin, now)["ownership"], "holds")
            path.write_bytes(wire)
            self.assertEqual(w.inspect_copy(path.read_bytes(), None, now)["ownership"], "unresolved")
            self.assertEqual(w.inspect_copy(path.read_bytes(), pin | {"revoked": True}, now)["ownership"], "fails")
            self.assertEqual(w.inspect_copy(path.read_bytes(), pin, now)["ownership"], "holds")

    def test_partition_duplicates_conflict_and_reassessment(self):
        left, right = {wire, copies["revision"]}, {copies["rotated"], copies["otherClaim"]}
        healed = left | right
        self.assertEqual((left | right) | left, (right | left) | right)
        def local(_scope, kid):
            return pin if kid == env["key_id"] else pin | {"public_key": json.loads(copies["rotated"])["public_key"]}
        visible, blocked = w.inventory(healed, local, now)
        self.assertEqual((len(healed), len(visible), blocked), (4, 3, set()))
        self.assertEqual(w.inventory([*healed, wire], local, now), (visible, blocked))
        self.assertEqual(w.inventory(healed, local, 1500), (set(), set()))
        self.assertEqual(w.inventory(healed, lambda *_: pin | {"revoked": True}, now), (set(), set()))
        fork_id = json.loads(copies["fork"])["report_id"]
        for order in itertools.permutations([wire, copies["fork"], copies["revision"]]):
            self.assertEqual(w.inventory(order, local, now), (
                {json.loads(copies["revision"])["report_id"]}, {golden["report_id"], fork_id}))
        self.assertEqual(len(healed), 4)


if __name__ == "__main__":
    unittest.main(verbosity=2)
