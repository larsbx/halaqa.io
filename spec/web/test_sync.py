"""Offline W5 controls. Only synthetic fixture keys. Run from repository root."""
from base64 import b64decode
from dataclasses import replace
from itertools import permutations
import json
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch

import sync as s

HERE = Path(__file__).resolve().parent
cases = json.loads(subprocess.check_output(["node", HERE / "w3/fixtures.mjs", "--cases"]))
packet = {k: s.Individual(b64decode(v)) for k, v in cases["copies"].items()}
old, new, fork = (packet[k] for k in ("original", "rotated", "fork"))
pin = cases["golden"]["pin"]
next_pin = pin | {"public_key": json.loads(new.wire)["public_key"]}
manifest = (HERE.parents[1] / "public/halaqa.json").read_bytes()
cross = json.loads(subprocess.check_output(["node", HERE / "w3/fixtures.mjs", "--sync"]))
one, two = [s.Release(manifest, b64decode(d)) for d in cross["bundles"]]
spki = dict(keyId=json.loads(one.detached)["keyId"], **{"from": 1200000}, until=1500000, revoked=False)
other = spki | {"keyId": json.loads(two.detached)["keyId"]}


def encode(data):
    return (json.dumps(data, ensure_ascii=False, indent=2) + "\n").encode()


def reader(*pins, release=(), sec=1250, ms=1250000, epoch=4):
    policy = dict(publisher="https://halaqa.io/", epoch=epoch, keys=release)
    return s.Reader(s.Seconds(sec), s.Milliseconds(ms), pins, encode(policy))


def repair(a, b):
    return s.reconcile(a, b, lambda _: True)


def counts(v):
    return (len(v.inventory.reports), len(v.inventory.copies),
            len(v.visible), len({a.report.identity for _, a, _ in v.conflicts}))


def replay():
    a, b = s.Store(":memory:"), s.Store(":memory:")
    try:
        a.receive([old])
        b.receive([new])
        yield "partition", counts(a.assess(reader(next_pin)))
        repair(a, b)
        yield "rotated", counts(a.assess(reader(next_pin)))
        yield "noPin", counts(b.assess(reader()))
        yield "both", counts(a.assess(reader(pin, next_pin)))
        a.receive([fork])
        yield "fork", counts(a.assess(reader(pin, next_pin)))
        yield "withdrawn", counts(a.assess(reader(pin | {"revoked": True}, next_pin)))
        yield "stale", counts(a.assess(reader(pin, next_pin, sec=1500)))
    finally:
        a.close()
        b.close()


class Sync(unittest.TestCase):
    def host(self, *packets, path=":memory:"):
        host = s.Store(path)
        self.addCleanup(host.close)
        host.receive(packets)
        return host

    def test_rotated_keys_repaired_despite_equal_report_indexes(self):
        a, b = self.host(old, one), self.host(new, two)
        before = a.inventory()
        self.assertEqual(before.reports, b.inventory().reports)
        self.assertEqual(repair(a, b), ({new, two}, {old, one}))
        a.receive([two, old, new, one])
        self.assertEqual(repair(b, a), (set(), set()))
        self.assertEqual(a.inventory(), b.inventory())
        self.assertEqual(counts(a.assess(reader(next_pin, release=[other]))), (13, 26, 13, 0))
        self.assertEqual(counts(b.assess(reader())), (13, 26, 0, 0))
        self.assertEqual(a.assess(reader(pin, next_pin, release=[spki, other])).visible, before.reports)

    def test_permitted_slice_only_and_interrupted_round(self):
        a, b = self.host(one, old), self.host(new, fork)
        self.assertEqual(s.reconcile(a, b, lambda _: 1), (set(), set()))
        permit = lambda p: p in {old, new}
        with patch.object(b, "receive", side_effect=OSError("partition")):
            with self.assertRaises(OSError):
                s.reconcile(a, b, permit)
        self.assertEqual(s.reconcile(a, b, permit), (set(), {old}))
        self.assertEqual({c.packet for c in a.inventory().copies}, {one, old, new})
        self.assertEqual({c.packet for c in b.inventory().copies}, {fork, old, new})

    def test_shared_w2_pair_is_only_a_cross_reference(self):
        individual = s.Individual(b64decode(cross["individual"]))
        local = pin | {"site": "https://halaqa.io/"}
        a = self.host(one, individual)
        v = a.assess(reader(local, release=[spki]))
        self.assertEqual(counts(v), (13, 13, 13, 0))
        self.assertEqual(len({(r.claim_id, r.w2) for r in v.visible}), 12)
        self.assertEqual(len(a.assess(reader(local)).visible), 1)
        self.assertEqual(len(a.assess(reader(release=[spki])).visible), 12)
        self.assertFalse(a.assess(reader(pin)).visible)

    def test_one_key_different_domains_and_clock_edges(self):
        bundle = json.loads(one.detached)
        raw = b64decode(pin["public_key"])
        self.assertEqual(b64decode(bundle["spki"] + "=", altchars=b"-_")[-32:], raw)
        self.assertNotEqual(s.w.digest(raw), spki["keyId"])
        a = self.host(old, one)
        self.assertEqual(counts(a.assess(reader(pin, release=[spki | {"keyId": s.w.digest(raw)}])))[2], 1)
        self.assertEqual(counts(a.assess(reader(release=[spki])))[2], 12)
        for sec, ms, n in [(1200, 1200000, 13), (1500, 1499999, 12),
                           (1499, 1500000, 1), (1250000, 1250, 0)]:
            self.assertEqual(len(a.assess(reader(pin, release=[spki], sec=sec, ms=ms)).visible), n)
        for wrong in [replace(reader(), seconds=s.Milliseconds(1250)),
                      replace(reader(), millis=s.Seconds(1250000)), reader(sec=True),
                      reader(pin, pin), reader(release=[spki, spki])]:
            with self.assertRaises(s.w.Refused):
                a.assess(wrong)
        self.assertFalse(a.assess(reader(pin | {"epoch": 5}, release=[spki], epoch=5)).visible)
        self.assertFalse(a.assess(reader(pin | {"con": True})).visible)

    def test_withdrawal_does_not_cross_domains_for_same_key(self):
        a, b = self.host(old, one), self.host(old, one)
        a.assess(reader(pin | {"revoked": True}))
        b.assess(reader(release=[spki | {"revoked": True}]))
        both = reader(pin, release=[spki])
        self.assertEqual(set(a.assess(both).observations.values()), {"fails", "recognised"})
        self.assertEqual(set(b.assess(both).observations.values()), {"holds", "revoked"})

    def test_partition_revocation_precedes_data_survives_restart(self):
        with tempfile.TemporaryDirectory() as d:
            path = Path(d) / "reader"
            a, b = self.host(path=path), self.host(old, one)
            a.assess(reader(pin | {"revoked": True}, release=[spki | {"revoked": True}]))
            a.close()
            a = self.host(path=path)
            repair(a, b)
            prior = reader(pin, release=[spki])
            self.assertEqual(set(a.assess(prior).observations.values()), {"fails", "revoked"})
            self.assertEqual(len(b.assess(prior).visible), 13)
            a.receive([new, two])
            self.assertEqual(len(a.assess(reader(next_pin, release=[other])).visible), 13)

    def test_unrecognised_fork_then_history_survives_rotation(self):
        with tempfile.TemporaryDirectory() as d:
            path = Path(d) / "reader"
            a = self.host(new, fork, packet["revision"], path=path)
            self.assertEqual(counts(a.assess(reader(next_pin))), (3, 3, 1, 0))
            # Neither key needs to be recognised at the same instant.
            self.assertEqual(counts(a.assess(reader(pin))), (3, 3, 1, 2))
            a.close()
            a = self.host(path=path)
            denied = reader(next_pin, pin | {"revoked": True})
            self.assertEqual(counts(a.assess(denied)), (3, 3, 0, 2))
            self.assertEqual(counts(a.assess(reader(pin, next_pin))), (3, 3, 0, 2))
            b = self.host()
            repair(a, b)
            self.assertEqual(counts(b.assess(reader(next_pin))), (3, 3, 1, 0))

    def test_orders_duplicates_and_late_deltas(self):
        expected = self.host(old, new, fork, packet["revision"]).inventory()
        for order in permutations((old, new, fork)):
            a = self.host(order[0])
            b = self.host(*order[1:])
            stale = b.inventory().missing_from(a.inventory())
            a.receive([packet["revision"], order[0]])
            a.receive(stale)
            a.receive(stale)
            repair(a, b)
            for state in (a, b):
                self.assertEqual(state.inventory(), expected)
                self.assertEqual(counts(state.assess(reader(pin, next_pin))), (3, 4, 1, 2))

    def test_synthetic_digest_aliases_preserve_each_witness(self):
        # Inject at the typed index boundary. No hash or signature is forged.
        x, = self.host(old).inventory().copies
        y, = self.host(packet["revision"]).inventory().copies
        for kind, alias in [("copy", replace(y, identity=x.identity)),
                            ("report", replace(y, report=replace(y.report, identity=x.report.identity)))]:
            a, b = (s.Inventory(frozenset([c])) for c in (x, alias))
            self.assertEqual(b.missing_from(a), {alias.packet})
            self.assertEqual(s.conflicts([x, alias], set()), {(kind, x, alias), (kind, alias, x)})
        other_scope = replace(y, report=replace(y.report, slot=("other", *x.report.slot[1:])))
        self.assertFalse(s.conflicts([x, other_scope], {x.report, other_scope.report}))

    def test_atomic_refusal_no_cross_domain_fallback(self):
        a = self.host(old)
        detached = json.loads(one.detached)
        detached["signatures"].pop()
        for bad in [replace(one, detached=encode(detached)), s.Individual(one.detached),
                    replace(one, detached=old.wire), s.Individual(b64decode(cases["bad"]["domain"])),
                    replace(one, manifest=manifest + b" "), {"recognised": True}]:
            with self.assertRaises(s.w.Refused):
                a.receive([new, bad])
            self.assertEqual(a.inventory(), self.host(old).inventory())

    def test_limits_across_batches_and_failed_recheck(self):
        a = self.host(old)
        with patch.object(s, "MAX_PACKETS", 2):
            a.receive([old, new])
            with self.assertRaisesRegex(s.w.Refused, "capacity"):
                a.receive([fork])
            with self.assertRaisesRegex(s.w.Refused, "batch count"):
                a.receive([old] * 3)
        with patch.object(s, "MAX_BYTES", len(old.wire) + len(new.wire)):
            with self.assertRaisesRegex(s.w.Refused, "capacity"):
                a.receive([fork])
        self.assertEqual(len(a.inventory().copies), 2)
        a.db.execute("UPDATE packets SET a=? WHERE a=?", (b"broken", old.wire))
        a.db.commit()
        with self.assertRaises(s.w.Refused):
            a.assess(reader(pin, next_pin))


if __name__ == "__main__":
    unittest.main(verbosity=2)
