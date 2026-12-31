"""Reference for following, weighing and consulting. See ../consultation.md.

A test aid for the model in formal/Consultation.lean. It authorizes nothing.
"""

import json
from pathlib import Path

VECTORS = Path(__file__).with_name("vectors.json")


def status(requirement, reports):
    """The status of one in-scope requirement, from admitted reports."""
    pro, con = [requirement, True] in reports, [requirement, False] in reports
    return {(1, 0): "holds", (0, 1): "fails", (1, 1): "contested", (0, 0): "unresolved"}[pro, con]


def permitted(inquiry, reports, option):
    required = inquiry["options"][option]["requires"]
    return bool(required) and all(status(r, reports) == "holds" for r in required)


def applies(rule, reports):
    """Conditions shown; impediments ruled out, or unreported and presumed absent."""
    shown = all(status(c, reports) == "holds" for c in rule["conditions"])
    clear = all(
        status(i["requirement"], reports) in ("fails", "unresolved" if i.get("absent_by_maxim") else "fails")
        for i in rule["impediments"]
    )
    return bool(rule["conditions"] or rule["impediments"]) and shown and clear


def live(inquiry, reports):
    """The established rules that apply here and whose act may be done."""
    return [
        rule for rule in inquiry["rules"]
        if applies(rule, reports) and permitted(inquiry, reports, rule["option"])
    ]


def counts(inquiry, response):
    return response["member"] in inquiry["members"] and (
        response["stance"] == "concur" or bool(response["grounds"])
    )


def top(inquiry, option):
    """The highest tier any proof cited for this option reaches, or None."""
    return max((p["tier"] for p in inquiry["options"][option].get("proofs", [])), default=None)


def outweighs(inquiry, heard, a, b):
    """By a proof of a higher tier, or within one tier by an advantage that weighs it."""
    mine, other = top(inquiry, a), top(inquiry, b)
    if mine is None or other is None or mine != other:
        return mine is not None and (other is None or mine > other)

    def prefers(x, y):
        return any(
            r["stance"] == "prefer" and r["about"] == y and r["better"] == x
            and mine in inquiry["advantages"].get(r["advantage"], [])
            for r in heard
        )

    return prefers(a, b) and not prefers(b, a)


def missing(inquiry, reports, option):
    """The requirements that do not hold, and their status."""
    required = inquiry["options"][option]["requires"]
    return {r: status(r, reports) for r in required if status(r, reports) != "holds"}


def course(inquiry, reports, responses):
    """{"follow" | "reconciled" | "later": option}, {"choose": options} or {"refer": reasons}."""
    named = {rule["option"] for rule in live(inquiry, reports)}
    if len(named) == 1:
        return {"follow": named.pop()}
    heard = [r for r in responses if counts(inquiry, r)]
    pooled = reports + [[r["requirement"], False] for r in heard if r["stance"] == "object"]
    offered = [o for o in inquiry["options"] if inquiry["options"][o].get("offered", True)]
    acceptable = [o for o in offered if top(inquiry, o) is not None and permitted(inquiry, pooled, o)]
    best = [o for o in acceptable if not any(outweighs(inquiry, heard, p, o) for p in acceptable)]
    for step in inquiry["order"]:
        if step == "weighed" and len(best) == 1:
            break
        if step != "weighed" and inquiry.get(step):
            option = inquiry[step]["option"]
            if permitted(inquiry, pooled, option):
                return {step: option}
            return {"refer": {option: missing(inquiry, pooled, option)}}
    if best:
        return {"choose": best}
    return {"refer": {
        o: missing(inquiry, pooled, o) | ({} if top(inquiry, o) is not None else {"proof": "none cited"})
        for o in offered
    }}


def concurrence(inquiry, option, responses):
    """How many independent origins have a member standing behind this option."""
    return len({
        inquiry["members"][r["member"]] for r in responses
        if counts(inquiry, r) and r["about"] == option and r["stance"] != "object"
    })


def allows(chosen, option):
    kind, value = next(iter(chosen.items()))
    return kind != "refer" and (option in value if kind == "choose" else option == value)


def accepted(inquiry, reports, responses, option):
    chosen = course(inquiry, reports, responses)
    return allows(chosen, option) and (
        "follow" in chosen or concurrence(inquiry, option, responses) >= inquiry["needed"]
    )


def sources(inquiry, reports, chosen, option):
    """What the course rests on: the rules followed, the settlement, or the option's proofs."""
    if not allows(chosen, option):
        return []
    kind = next(iter(chosen))
    basis = {
        "follow": lambda: live(inquiry, reports),
        "choose": lambda: inquiry["options"][option]["proofs"],
    }.get(kind, lambda: [inquiry[kind]])()
    return sorted({b["source"] for b in basis})


def record(inquiry, reports, responses, option):
    """What a decision leaves behind: its course, its basis and every disagreement."""
    chosen = course(inquiry, reports, responses)
    return {
        "option": option,
        "course": chosen,
        "sources": sources(inquiry, reports, chosen, option),
        "reports": reports,
        "responses": responses,
        "dissent": [r for r in responses if r["stance"] != "concur"],
        "accepted": accepted(inquiry, reports, responses, option),
    }


def load():
    return json.loads(VECTORS.read_text(encoding="utf-8"))
