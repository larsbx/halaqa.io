"""W6 checks using actual W5 bytes and independent, synthetic checkpoint keys."""
from base64 import b64decode
from dataclasses import replace
from itertools import permutations
import json
from pathlib import Path
import subprocess
import tempfile
import unittest

import checkpoint as c
import sync as s
import test_sync as fixture

HERE = Path(__file__).resolve().parent
data = json.loads(subprocess.check_output(["node", HERE / "checkpoint-fixtures.mjs"]))
scope, release, root = data["scope"], data["release"], data["anchor"]
old, new, unknown = data["keys"]
a, b = s.AuthorId(data["a"]), s.AuthorId(data["b"])
wire = {name: b64decode(v["wire"]) for name, v in data["records"].items()}


def tag(name):
    return data["records"][name]["tag"]


def policy(stream=scope, age=30):
    return c.Policy(tuple(c.Grant(key, 1, 128, c.ACTIONS, c.stream_id(stream))
                          for key in (old, new)), s.Seconds(age))


def reader(t):
    return fixture.reader(fixture.pin, sec=t, ms=1000*t)


def assess(j, store, t, *names, p=None, **kw):
    j.receive(wire[n] for n in names)
    return j.assess(p or policy(), store, reader(t), **kw)


def reports():
    store = s.Store(":memory:")
    store.receive([fixture.old, fixture.packet["revision"]])
    return store


def replay(checker=None):
    """The compared rows include both old and successor lifecycle states."""
    host, db = reports(), c.Journal(":memory:", scope, root, checker=checker)
    try:
        for label, now, names, head in [
            ("start", 1200, ["start"], None), ("partition", 1229, [], None),
            ("expiry", 1230, ["start"], None), ("gap", 1230, ["stop"], None),
            ("repair", 1230, ["replace"], None), ("retry", 1230, ["start"], None),
            ("rollback", 1230, [], "start"), ("clock", 1229, [], None),
            ("pulse", 1231, ["beat"], None), ("fork", 1232, ["other"], None)]:
            yield label, assess(db, host, now, *names, advertised=tag(head) if head else None)
    finally:
        db.close()
        host.close()


def edge_replays(checker=None):
    groups = [
        [("early", 1219, ["start", "replace", "stop"], None), ("due", 1220, [], "stop"),
         ("clockAfterWithdrawal", 1219, [], None)],
        [("forkBeyondGap", 1220, ["replace", "other"], None), ("forkFilled", 1221, ["start"], None)],
        [("unseenHead", 1220, ["start"], "stop"), ("matched", 1220, [], "start"),
         ("noW5", 1220, [], None), ("lostGrant", 1220, [], None)],
        [("empty", 1200, [], None), ("anchorOnly", 1200, [], "anchor"),
         ("permuted", 1220, ["stop", "start", "replace", "start"], "stop")],
        [("clockHigh", 1230, ["start"], None), ("clockEarly", 1205, ["replace"], None)],
        [("invalidParent", 1220, ["start", "wrongParent"], None), ("lostFork", 1220, [], None)],
    ]
    for group in groups:
        host, db = reports(), c.Journal(":memory:", scope, root, checker=checker)
        try:
            for name, now, names, head in group:
                db.receive(wire[n] for n in names)
                p = replace(policy(), grants=()) if name in ("lostGrant", "lostFork") else policy()
                local = fixture.reader(sec=now, ms=1000*now) if name == "noW5" else reader(now)
                advertised = root if head == "anchor" else tag(head) if head else None
                yield name, db.assess(p, host, local, advertised=advertised)
        finally:
            db.close()
            host.close()


class Checkpoint(unittest.TestCase):
    checker = None

    def setUp(self):
        self.store = reports()
        self.addCleanup(self.store.close)

    def journal(self, path=":memory:", stream=scope):
        j = c.Journal(path, stream, root, checker=self.checker)
        self.addCleanup(j.close)
        return j

    def test_reader_regressions(self):
        cases = dict(edge_replays(self.checker))
        early = cases["early"]
        self.assertEqual((early.status, early.floor.height, early.floor.tag, early.listed),
                         ("future", 2, tag("replace"), {b}))
        self.assertEqual(early.pending, {tag("stop")})
        self.assertEqual(cases["due"].retired, {a:b, b:None})
        retained = cases["clockAfterWithdrawal"]
        self.assertEqual((retained.status, retained.floor.height, retained.retired),
                         ("rollback", 3, {a:b, b:None}))
        self.assertEqual(cases["anchorOnly"].status, "unknownHead")
        self.assertEqual(cases["invalidParent"].status, "fork")
        self.assertEqual(cases["lostFork"].status, "fork")
        for name in ("forkBeyondGap", "forkFilled"):
            self.assertEqual(cases[name].status, "fork")
            self.assertEqual(cases[name].conflicts, {tag("replace"), tag("other")})
        self.assertEqual(cases["unseenHead"].status, "unknownHead")
        self.assertEqual(cases["matched"].candidates, {a})
        self.assertEqual(cases["lostGrant"].status, "unrecognised")
        self.assertEqual(cases["clockEarly"].floor.height, 1)
        for name, view in cases.items():
            if name != "matched":
                self.assertFalse(view.candidates, name)

    def test_boundary_and_no_refresh_by_retry(self):
        j = self.journal()
        self.assertEqual(assess(j, self.store, 1199).status, "missing")
        self.assertEqual(assess(j, self.store, 1199, "start").status, "future")
        self.assertEqual(assess(j, self.store, 1200).candidates, {a})
        self.assertEqual(assess(j, self.store, 1229).status, "fresh")
        self.assertEqual(assess(j, self.store, 1230, "start").status, "stale")
        self.assertEqual(assess(j, self.store, 1250, p=policy(age=999)).status, "stale")
        self.assertEqual(assess(j, self.store, 1249).status, "rollback")
        for bad in (s.Milliseconds(1230), s.Seconds(True), s.Seconds(0)):
            with self.assertRaises(c.w.Refused):
                assess(j, self.store, 1251, p=replace(policy(), max_age=bad))
        with self.assertRaisesRegex(c.w.Refused, "clock pair"):
            j.assess(policy(), self.store, fixture.reader(fixture.pin, sec=1210, ms=1210))

    def test_partition_missing_link_then_repair(self):
        left, right = self.journal(), self.journal()
        v = assess(left, self.store, 1221, "start")
        r = assess(right, self.store, 1221, "start", "replace", "stop")
        self.assertEqual(v.candidates, {a})
        self.assertFalse(r.candidates)
        c.reconcile(left, right, lambda x: x != wire["replace"])
        partial = assess(left, self.store, 1222)
        self.assertEqual((partial.status, partial.pending), ("gap", {tag("stop")}))
        self.assertFalse(partial.candidates)
        c.reconcile(left, right, lambda _: True)
        healed = assess(left, self.store, 1223)
        self.assertEqual(healed, assess(right, self.store, 1223))
        self.assertEqual(healed.retired, {a:b, b:None})
        self.assertEqual(healed.reassess({"a":[a], "b":[b], "both":[a,b], "empty":[]}),
                         {"a", "b", "both"})
        self.assertEqual(len(self.store.inventory().reports), 2)

    def test_replacement_does_not_import_recognition(self):
        j = self.journal()
        empty = s.Store(":memory:")
        self.addCleanup(empty.close)
        empty.receive([fixture.old])
        v = assess(j, empty, 1210, "start", "replace")
        self.assertEqual((v.listed, v.retired, v.candidates), ({b}, {a:b}, set()))
        empty.receive([fixture.packet["revision"]])
        self.assertEqual(assess(j, empty, 1211).candidates, {b})
        self.assertFalse(j.assess(policy(), empty, fixture.reader()).candidates)
        self.assertFalse(assess(j, empty, 1251).candidates)

    def test_delivery_order_does_not_claim_a_tip(self):
        for order in permutations(("start", "replace", "stop")):
            j = self.journal()
            x = assess(j, self.store, 1221, *order)
            self.assertEqual((x.status, x.floor.height, x.retired), ("fresh", 3, {a:b,b:None}))
            self.assertEqual(assess(j, self.store, 1221, "start"), x)
            for low in (tag("replace"), root):
                y = assess(j, self.store, 1221, advertised=low)
                self.assertEqual((y.status, y.floor), ("rollback", x.floor))

    def test_fork_before_and_after_restart(self):
        with tempfile.TemporaryDirectory() as d:
            path = Path(d) / "journal"
            j = self.journal(path)
            before = assess(j, self.store, 1220, "start", "replace", "stop")
            held = assess(j, self.store, 1221, "other")
            self.assertEqual(held.conflicts, {tag("replace"),tag("other")})
            self.assertEqual(held.floor.height, before.floor.height)
            self.assertEqual(held.retired, before.retired)
            self.assertFalse(held.listed)
            j.close()
            again = assess(self.journal(path), self.store, 1222, "beat")
            self.assertEqual((again.status, again.candidates), ("fork", set()))
            self.assertEqual(again.retired, before.retired)
            with self.assertRaisesRegex(c.w.Refused, "wrong journal"):
                self.journal(path, release)

    def test_restore_requires_independent_witness(self):
        j, restored = self.journal(), self.journal()
        high = assess(j, self.store, 1220, "start", "replace", "stop").floor
        self.assertEqual(assess(restored, self.store, 1220, "start").status, "fresh")
        with self.assertRaisesRegex(c.w.Refused, "storage rollback"):
            assess(restored, self.store, 1220, witness=high)
        c.reconcile(restored, j, lambda _: True)
        repaired = assess(restored, self.store, 1220)
        self.assertEqual(repaired.floor, high)
        self.assertFalse(assess(restored, self.store, 1220, witness=high).candidates)

    def test_equal_height_restore_detects_lost_pending_or_denial(self):
        current, backup = self.journal(), self.journal()
        assess(backup, self.store, 1220, "start")
        gap = assess(current, self.store, 1220, "start", "stop")
        with self.assertRaisesRegex(c.w.Refused, "storage rollback"):
            assess(backup, self.store, 1220, witness=gap.floor)
        assess(backup, self.store, 1220, "stop")
        denial = assess(current, self.store, 1220,
                        p=replace(policy(), revoked=frozenset({new})))
        with self.assertRaisesRegex(c.w.Refused, "storage rollback"):
            assess(backup, self.store, 1220, witness=denial.floor)
        substituted = replace(gap.floor, tag=tag("other"))
        with self.assertRaisesRegex(c.w.Refused, "storage rollback"):
            assess(backup, self.store, 1220, witness=substituted)

    def test_independent_branches_cannot_pick_a_winner_after_repair(self):
        left, right = self.journal(), self.journal()
        x = assess(left, self.store, 1210, "start", "replace")
        y = assess(right, self.store, 1210, "start", "other")
        self.assertEqual(x.candidates, {b})
        self.assertFalse(y.candidates)
        c.reconcile(left, right, lambda _: True)
        for j, prior in [(left, x), (right, y)]:
            held = assess(j, self.store, 1211)
            self.assertEqual(held.status, "fork")
            self.assertEqual(held.floor.tag, prior.floor.tag)
            self.assertEqual(held.retired, prior.retired)
            self.assertFalse(held.candidates)
        self.assertEqual(left.inventory(), right.inventory())

    def test_wrong_parent_time_cycle_and_republication(self):
        for suffix in [("wrongParent",), ("backdate",), ("self",), ("replace","cycle"),
                       ("replace","stop","beat","revive")]:
            v = assess(self.journal(), self.store, 1242, "start", *suffix)
            self.assertEqual((v.status, v.candidates), ("fork", set()))

    def test_key_competence_rotation_and_local_denial(self):
        j = self.journal()
        limited = c.Grant(old, 1, 2, frozenset({"publish"}), c.stream_id(scope))
        v = assess(j, self.store, 1210, "start", "replace", "stranger",
                   p=replace(policy(), grants=(limited,)), advertised=tag("replace"))
        self.assertEqual((v.status, v.floor.height), ("unknownHead", 1))
        ok = assess(j, self.store, 1220, "stop")
        self.assertEqual((ok.status, ok.floor.height), ("fresh", 3))
        denied = replace(policy(), revoked=frozenset({new}))
        self.assertEqual(assess(j, self.store, 1221, p=denied).status, "unrecognised")
        self.assertEqual(assess(j, self.store, 1222).status, "unrecognised")
        other = self.journal()
        c.reconcile(other, j, lambda _: True)
        self.assertEqual(assess(other, self.store, 1222).status, "fresh")

    def test_resigning_same_body_and_w5_key_revocation(self):
        j = self.journal()
        v = assess(j, self.store, 1200, "start", "alternative")
        self.assertEqual((len(j.inventory()), v.floor.height, v.candidates), (2,1,{a}))
        p = replace(policy(), revoked=frozenset({old}))
        self.assertEqual(assess(j, self.store, 1201, p=p).candidates, {a})
        revoked = fixture.reader(fixture.pin | {"revoked":True}, sec=1201, ms=1201000)
        self.assertFalse(j.assess(p, self.store, revoked).candidates)

    def test_malformed_batch_rolls_back(self):
        j = self.journal()
        for bad in [wire["foreign"], wire["wrongDomain"], wire["badHeight"],
                    wire["start"]+b" ", fixture.old.wire, wire["start"].replace(b'1200',b'1201')]:
            with self.assertRaises(c.w.Refused):
                j.receive([wire["start"], bad])
            self.assertFalse(j.inventory())

    def test_release_disjoint_and_exact(self):
        j = self.journal(stream=release)
        self.store.receive([fixture.one])
        j.receive([wire["release"]])
        v = j.assess(policy(release), self.store, fixture.reader(fixture.pin, release=[fixture.spki]))
        self.assertEqual(v.status, "stale")
        r = fixture.reader(fixture.pin, release=[fixture.spki], sec=1210, ms=1210000)
        v = j.assess(policy(release), self.store, r)
        self.assertEqual(v.status, "rollback")
        j = self.journal(stream=release)
        j.receive([wire["release"]])
        v = j.assess(policy(release), self.store, r)
        self.assertEqual(len(v.candidates), 1)
        self.assertIsInstance(next(iter(v.candidates)), s.ReleaseId)
        j.receive([wire["releaseStop"]])
        self.assertFalse(j.assess(policy(release), self.store, r).candidates)
        with self.assertRaises(c.w.Refused):
            c.reconcile(j, self.journal(), lambda _: True)


if __name__ == "__main__":
    unittest.main(verbosity=2)
