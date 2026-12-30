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


def counts(inquiry, response):
    return response["member"] in inquiry["members"] and (
        response["stance"] == "concur" or bool(response["grounds"])
    )


def outweighs(inquiry, heard, a, b):
    strength = {o: inquiry["options"][o]["strength"] for o in (a, b)}
    if strength[a] != strength[b]:
        return strength[a] > strength[b]

    def prefers(x, y):
        return any(r["stance"] == "prefer" and r["about"] == y and r["better"] == x for r in heard)

    return prefers(a, b) and not prefers(b, a)


def course(inquiry, reports, responses):
    """{"follow": option}, {"choose": options} or {"refer": reasons}."""
    live = {
        rule["option"] for rule in inquiry["rules"]
        if applies(rule, reports) and permitted(inquiry, reports, rule["option"])
    }
    if len(live) == 1:
        return {"follow": live.pop()}
    heard = [r for r in responses if counts(inquiry, r)]
    pooled = reports + [[r["requirement"], False] for r in heard if r["stance"] == "object"]
    offered = [o for o in inquiry["options"] if inquiry["options"][o].get("offered", True)]
    acceptable = [o for o in offered if permitted(inquiry, pooled, o)]
    best = [o for o in acceptable if not any(outweighs(inquiry, heard, p, o) for p in acceptable)]
    if best:
        return {"choose": best}
    return {"refer": {
        o: {r: status(r, pooled) for r in inquiry["options"][o]["requires"] if status(r, pooled) != "holds"}
        for o in offered
    }}


def concurrence(inquiry, option, responses):
    """How many independent origins have a member standing behind this option."""
    return len({
        inquiry["members"][r["member"]] for r in responses
        if counts(inquiry, r) and r["about"] == option and r["stance"] != "object"
    })


def accepted(inquiry, reports, responses, option):
    chosen = course(inquiry, reports, responses)
    if "follow" in chosen:
        return option == chosen["follow"]
    return option in chosen.get("choose", []) and concurrence(inquiry, option, responses) >= inquiry["needed"]


def record(inquiry, reports, responses, option):
    """What a decision leaves behind: its course, its basis and every disagreement."""
    chosen = course(inquiry, reports, responses)
    return {
        "option": option,
        "course": chosen,
        "sources": sorted({r["source"] for r in inquiry["rules"] if r["option"] == option and "follow" in chosen}),
        "reports": reports,
        "responses": responses,
        "dissent": [r for r in responses if r["stance"] != "concur"],
        "accepted": accepted(inquiry, reports, responses, option),
    }


def load():
    return json.loads(VECTORS.read_text(encoding="utf-8"))
