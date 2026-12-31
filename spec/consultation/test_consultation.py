"""Check the reference against its vectors and, with --lean-table, the Lean model."""

import itertools
import random
import sys
import unittest

import consultation as c


def with_changes(inquiry, case):
    """The inquiry, with the proofs and settlements this case replaces."""
    options = {
        name: {**option, "proofs": case.get("proofs", {}).get(name, option.get("proofs", []))}
        for name, option in inquiry["options"].items()
    }
    return {**inquiry, "options": options, **case.get("settled", {}), "order": case.get("order", inquiry["order"])}


class Consultation(unittest.TestCase):
    def setUp(self):
        data = c.load()
        self.inquiry, self.cases = data["inquiry"], data["cases"]

    def test_vectors(self):
        for case in self.cases:
            with self.subTest(case["name"]):
                inquiry = with_changes(self.inquiry, case)
                reports, responses = case["reports"], case["responses"]
                got = c.course(inquiry, reports, responses)
                self.assertEqual(next(iter(got)), next(iter(case["course"])))
                self.assertEqual(got, case["course"])
                for option, expected in case.get("accepted", {}).items():
                    self.assertEqual(c.accepted(inquiry, reports, responses, option), expected, option)
                for option, expected in case.get("sources", {}).items():
                    self.assertEqual(c.record(inquiry, reports, responses, option)["sources"], expected, option)

    def test_order_and_repetition_change_nothing(self):
        shuffle = random.Random(0).shuffle
        for case in self.cases:
            again = case["responses"] * 2
            shuffle(again)
            inquiry = with_changes(self.inquiry, case)
            self.assertEqual(c.course(inquiry, case["reports"], again), case["course"], case["name"])

    def test_dissent_is_recorded(self):
        for case in self.cases:
            kept = c.record(self.inquiry, case["reports"], case["responses"], "restart")["dissent"]
            self.assertEqual(kept, [r for r in case["responses"] if r["stance"] != "concur"])

    def test_sources_are_the_rules_followed(self):
        case = self.cases[0]
        unshown = {"option": "roll-back", "conditions": ["never-shown"], "impediments": [], "source": "runbook-2"}
        inquiry = {**self.inquiry, "rules": [*self.inquiry["rules"], unshown]}
        for option, sources in (("roll-back", ["runbook-1"]), ("restart", [])):
            self.assertEqual(c.record(inquiry, case["reports"], [], option)["sources"], sources)


def small(order, with_rule, tiers, settled):
    """The inquiry that `table` in formal/ConsultationCases.lean enumerates."""
    return {
        "rules": [{"option": 0, "conditions": [0], "source": 1,
                   "impediments": [{"requirement": 1, "absent_by_maxim": 11}]}] if with_rule else [],
        "options": {n: {"requires": [n % 2], "proofs": [{"tier": t, "source": 0} for t in tiers[n]]} for n in range(3)},
        "order": order,
        "advantages": {1: [1, 2], 5: [2]},
        **{how: {"option": option, "source": 0} for how, option in settled.items()},
        "members": {1: 1, 2: 2, 3: 3},
        "needed": 1,
    }


CITATIONS = [([1], [1], [1]), ([1, 2], [1], [1]), ([1], [], [1]), ([2], [2], [2, 1])]
SETTLEMENTS = [{}, {"reconciled": 1}, {"later": 2}, {"reconciled": 1, "later": 2}]
ORDERS = [["reconciled", "later", "weighed"], ["later", "weighed", "reconciled"]]
BASES = [[], [[0, True]], [[1, True]], [[0, True], [1, True]], [[0, True], [1, False]],
         [[0, True], [0, False], [1, True]]]


def said(member, about, stance, grounds, **rest):
    return {"member": member, "about": about, "stance": stance, "grounds": grounds, **rest}


POOL = [said(1, 0, "concur", []), said(1, 0, "prefer", [5], better=2, advantage=1), said(2, 2, "prefer", [6], better=0, advantage=1),
        said(2, 1, "object", [7], requirement=1), said(3, 1, "object", [], requirement=1),
        said(9, 0, "object", [8], requirement=0), said(3, 2, "prefer", [4], better=1, advantage=5)]


def subsets(items):
    if not items:
        return [[]]
    rest = subsets(items[1:])
    return rest + [[items[0], *s] for s in rest]


def key(chosen):
    kind, value = next(iter(chosen.items()))
    if kind == "refer":
        return kind
    return f"{kind} " + (" ".join(map(str, value)) if kind == "choose" else str(value))


def compare_lean_table():
    actual = sys.stdin.read().splitlines()
    expected = [
        key(c.course(small(order, with_rule, tiers, settled), base, responses))
        for order, with_rule, tiers, settled, base in itertools.product(ORDERS, (False, True), CITATIONS, SETTLEMENTS, BASES)
        for responses in subsets(POOL)
    ]
    unittest.TestCase().assertEqual(actual, expected)
    print(f"{len(expected)} courses match Lean")


if __name__ == "__main__":
    if sys.argv[1:] == ["--lean-table"]:
        compare_lean_table()
    else:
        unittest.main()
