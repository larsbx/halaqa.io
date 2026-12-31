"""Exercise real transactions against the independent Lean validator."""
from dataclasses import replace
import os
from pathlib import Path
import sqlite3
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

import checkpoint as c
from check_time import LeanChecker, Mismatch
from test_checkpoint import (Checkpoint, a, assess, b, edge_replays, new, old, policy,
                             reader, replay, reports, root, scope, tag, wire)


class Recovery(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.path = Path(directory.name) / "reader.db"
        self.store = reports()
        self.addCleanup(self.store.close)

    def journal(self, path=None):
        j = c.Journal(path or self.path, scope, root, checker=self.checker)
        self.addCleanup(j.close)
        return j

    def test_all_signed_rows(self):
        rows = [*replay(self.checker), *edge_replays(self.checker)]
        self.assertEqual(len(dict(rows)), 26)

    def test_lower_witness_must_be_on_committed_branch(self):
        j = self.journal()
        valid = assess(j, self.store, 1210, "start", "replace").floor
        assess(j, self.store, 1220, "stop")
        held = assess(j, self.store, 1220, "other")
        j.close()
        j = self.journal()
        # Both tags really are observed. A fork hides the ancestor from
        # a scan which merely follows the current unambiguous prefix.
        bad = replace(valid, tag=tag("other"), observed=frozenset({tag("start"), tag("other")}))
        for witness in (bad, replace(valid, anchor=tag("beat")), replace(valid, clock=1221)):
            with self.assertRaisesRegex(c.w.Refused, "storage rollback"):
                assess(j, self.store, 1220, witness=witness)
            self.assertEqual(j._floor(), held.floor)
        self.assertEqual(assess(j, self.store, 1220, witness=valid), held)

    def test_recover_before_new_grant_can_mask_lost_rows(self):
        j = self.journal()
        assess(j, self.store, 1220, "start", "replace", "stop")
        with j.db:
            j.db.execute("DELETE FROM seen WHERE tag=?", (tag("replace"),))
        with self.assertRaisesRegex(c.w.Refused, "lost prefix"):
            assess(j, self.store, 1221)
        self.assertNotIn(tag("replace"), j._floor().observed)
        with j.db:
            j.db.execute("INSERT INTO seen VALUES(?)", (tag("replace"),))
            j.db.execute("DELETE FROM evidence WHERE wire=?", (wire["stop"],))
        with self.assertRaisesRegex(c.w.Refused, "lost evidence"):
            assess(j, self.store, 1221)
        with j.db:
            j.db.execute("DELETE FROM memory")
        j.close()
        with self.assertRaisesRegex(c.w.Refused, "missing floor"):
            self.journal()

    def test_backup_loses_pending_then_denial(self):
        j = self.journal()
        first = assess(j, self.store, 1220, "start").floor
        backup = self.path.with_suffix(".backup")
        other = sqlite3.connect(backup)
        j.db.backup(other)
        other.close()
        gap = assess(j, self.store, 1220, "stop")
        deny = replace(policy(), revoked=frozenset({new}))
        blocked = assess(j, self.store, 1220, p=deny)
        j.close()
        restored = self.journal(backup)
        with self.assertRaisesRegex(c.w.Refused, "storage rollback"):
            assess(restored, self.store, 1220, witness=gap.floor)
        self.assertEqual(restored._floor(), first)
        self.assertEqual(assess(restored, self.store, 1220, "stop"), gap)
        with self.assertRaisesRegex(c.w.Refused, "storage rollback"):
            assess(restored, self.store, 1220, witness=blocked.floor)
        self.assertEqual(assess(restored, self.store, 1220, p=deny), blocked)
        restored.close()
        self.assertEqual(assess(self.journal(backup), self.store, 1220, witness=blocked.floor), blocked)

    def test_interrupted_projection_and_committed_restart(self):
        j = self.journal()
        prior = assess(j, self.store, 1200, "start")
        j.receive([wire["replace"], wire["stop"]])
        j.close()
        # Terminate the writer after the SQL writes, before the context
        # manager commits. Receipt of the packets was a separate transaction.
        child = """
import os, sys
from test_checkpoint import c, scope, root, reports, policy, reader
class Crash(c.Journal):
    def _project(self, *args):
        result = super()._project(*args)
        if self.db.in_transaction and result.floor.height == 3:
            os._exit(73)
j = Crash(sys.argv[1], scope, root)
j.assess(policy(), reports(), reader(1220))
"""
        proc = subprocess.run([sys.executable, "-c", child, str(self.path)],
                              cwd=Path(__file__).parent, timeout=60)
        self.assertEqual(proc.returncode, 73)
        j = self.journal()
        self.assertEqual(j._floor(), prior.floor)
        self.assertEqual(len(j.inventory()), 3)
        committed = assess(j, self.store, 1220, witness=prior.floor)
        self.assertEqual(committed.retired, {a:b, b:None})
        j.close()
        self.assertEqual(assess(self.journal(), self.store, 1220, witness=committed.floor), committed)

    def test_partition_restart_one_sided_repair_and_retry(self):
        left, right = self.journal(), self.journal(self.path.with_suffix(".peer"))
        peer = reports()
        self.addCleanup(peer.close)
        assess(left, self.store, 1220, "start", "alternative")
        assess(right, peer, 1220, "start", "replace", "stop")
        c.reconcile(left, right, lambda x: x == wire["stop"])
        gap = assess(left, self.store, 1221)
        self.assertEqual((gap.status, gap.pending), ("gap", {tag("stop")}))
        left.close()
        left = self.journal()
        self.assertEqual(assess(left, self.store, 1221, witness=gap.floor), gap)
        with patch.object(right, "receive", side_effect=OSError("interrupted")):
            with self.assertRaises(OSError):
                c.reconcile(left, right, lambda _: True)
        self.assertNotEqual(left.inventory(), right.inventory())
        right.close()
        right = self.journal(self.path.with_suffix(".peer"))
        for _ in range(2):
            c.reconcile(right, left, lambda _: True)
            self.assertEqual(left.inventory(), right.inventory())
            x = assess(left, self.store, 1222, witness=gap.floor)
            self.assertEqual(x, assess(right, peer, 1222))
            self.assertEqual(x.retired, {a:b, b:None})
        denied = replace(policy(), revoked=frozenset({old}))
        self.assertEqual(assess(left, self.store, 1223, p=denied).status, "unrecognised")
        c.reconcile(left, right, lambda _: True)
        self.assertEqual(assess(right, peer, 1223).status, "fresh")
        self.assertFalse(right._floor().revoked)

    def test_mutated_observation_and_sql_writes_abort(self):
        j = self.journal()
        before = assess(j, self.store, 1200, "start").floor
        j.receive([wire["replace"]])
        with patch.object(j, "_recover", side_effect=c.w.Refused("false refusal")):
            with self.assertRaisesRegex(Mismatch, "read"):
                j.assess(policy(), self.store, reader(1210))
        project = j._project
        for change in (dict(status="gap"), dict(listed={a}), dict(retired={}),
                       dict(candidates={a}), dict(candidates=set()),
                       dict(pending={tag("replace")}), dict(conflicts={tag("start")})):
            with self.subTest(change=change), patch.object(
                    j, "_project", lambda *args: replace(project(*args), **change)):
                with self.assertRaisesRegex(Mismatch, "read"):
                    j.assess(policy(), self.store, reader(1210))
                self.assertEqual(j._floor(), before)
        j.db.execute("""CREATE TRIGGER skew AFTER UPDATE ON memory
                        BEGIN UPDATE memory SET clock = NEW.clock + 1; END""")
        with self.assertRaisesRegex(Mismatch, "read"):
            j.assess(policy(), self.store, reader(1210))
        self.assertEqual(j._floor(), before)
        j.db.execute("DROP TRIGGER skew")
        j.db.execute("""CREATE TRIGGER lose AFTER INSERT ON evidence
                        BEGIN DELETE FROM evidence WHERE wire = NEW.wire; END""")
        with self.assertRaisesRegex(Mismatch, "deliver"):
            j.receive([wire["stop"]])
        self.assertNotIn(wire["stop"], j.inventory())
        self.assertEqual(assess(j, self.store, 1210).candidates, {b})

    def test_denial_must_reach_disk(self):
        j = self.journal()
        j.db.execute("""CREATE TRIGGER lose AFTER INSERT ON denied
                        BEGIN DELETE FROM denied WHERE pub = NEW.pub; END""")
        with self.assertRaisesRegex(Mismatch, "deny"):
            j.assess(replace(policy(), revoked=frozenset({old})), self.store, reader(1200))
        self.assertFalse(j._floor().revoked)

    def test_learnt_denial_survives_w5_failure(self):
        j = self.journal()
        prior = assess(j, self.store, 1200, "start").floor
        with patch.object(self.store, "assess", side_effect=OSError("W5 unavailable")):
            with self.assertRaises(OSError):
                j.assess(replace(policy(), revoked=frozenset({old})), self.store, reader(1201))
        j.close()
        j = self.journal()
        self.assertEqual(j._floor(), replace(prior, revoked=frozenset({old})))
        self.assertEqual(assess(j, self.store, 1201).status, "unrecognised")


if __name__ == "__main__":
    with LeanChecker(os.environ.get("LEAN", "lean")) as checker:
        Checkpoint.checker = Recovery.checker = checker
        unittest.main(verbosity=2)
