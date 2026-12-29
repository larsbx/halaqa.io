#!/usr/bin/env python3
"""Run both duty ledgers against the same expected and model-derived checkpoints."""

import json
import os
from pathlib import Path
import re
import shutil
import subprocess
from tempfile import TemporaryDirectory

from replay import HERE, ROOT, PREPARE, quint_literal


def literal(event):
    parts = event.split(":")
    name = parts[0]
    if len(parts) == 1:
        if not re.fullmatch(r"[A-Z][A-Za-z]+", name):
            raise ValueError(f"Invalid context event: {event!r}")
        return f"ContextInput({PREPARE.get(name, name)})"
    epoch = parts[1]
    if epoch not in {"First", "Next"}:
        raise ValueError(f"Invalid epoch: {event!r}")
    match parts:
        case ["open", _]:
            return f"OpenCommunal({epoch})"
        case ["refer", _]:
            return f"ReferCommunal({epoch})"
        case ["assign", _, slot, bearer, basis, work, approved, indispensable]:
            if bearer not in {"A", "B"} or basis not in {"Factual", "Executive"} or work not in {"Perform", "Ensure"}:
                raise ValueError(f"Invalid assignment: {event!r}")
            if {approved, indispensable} - {"true", "false"}:
                raise ValueError(f"Invalid approval flags: {event!r}")
            fields = (f"epoch: {epoch}, slot: {slot_index(slot)}, bearer: {json.dumps(bearer)}, "
                      f"basis: {json.dumps(basis)}, work: {json.dumps(work)}, "
                      f"approved: {approved}, indispensable: {indispensable}")
            return "OpenPersonal({ " + fields + " })"
        case ["community", _, actor, sufficient] if actor in {"A", "B"} and sufficient in {"true", "false"}:
            return f"RecordCommunal({{ epoch: {epoch}, actor: {json.dumps(actor)}, sufficient: {sufficient} }})"
        case ["personal", _, slot, actor, work] if actor in {"A", "B"} and work in {"Perform", "Ensure"}:
            return (f"RecordPersonal({{ epoch: {epoch}, slot: {slot_index(slot)}, "
                    f"actor: {json.dumps(actor)}, work: {json.dumps(work)} }})")
        case ["refer", _, slot]:
            return f"ReferPersonal({{ epoch: {epoch}, slot: {slot_index(slot)} }})"
        case _:
            raise ValueError(f"Invalid ledger event: {event!r}")


def slot_index(slot):
    if slot not in {"One", "Two"}:
        raise ValueError(f"Invalid slot: {slot!r}")
    return 0 if slot == "One" else 1


def check_expectations(scenario, checkpoints):
    label = scenario["name"]
    if len(checkpoints) != len(scenario["events"]):
        raise ValueError(f"{label}: missing ledger checkpoints")
    refused = [n for n, checkpoint in enumerate(checkpoints, 1) if not checkpoint["accepted"]]
    if refused != scenario["refused"]:
        raise ValueError(f"{label}: refused steps {refused}, expected {scenario['refused']}")
    for point in scenario["expect"]:
        ledger = checkpoints[point["step"] - 1]["ledger"]
        for collection in ("communal", "personal"):
            for index, fields in point.get(collection, {}).items():
                actual = ledger[collection][int(index)]
                if any(actual[field] != value for field, value in fields.items()):
                    raise ValueError(f"{label} step {point['step']}: {collection}[{index}] is {actual!r}, expected {fields!r}")


def test_source(scenarios, checkpoints):
    lines = [
        "module cross_circle_duties_replay {",
        '  import cross_circle.* from "./cross_circle"',
        '  import cross_circle_duties.* from "./cross_circle_duties"',
        "  pure def ledgerHistory(events: List[LedgerEvent]): List[LedgerAttempt] = {",
        "    val start = { ledger: ledgerInitial, observed: List() }",
        "    events.foldl(start, (trace, event) => {",
        "      val observedStep = ledgerAttempt(trace.ledger, event)",
        "      { ledger: observedStep.ledger, observed: trace.observed.append(observedStep) }",
        "    }).observed",
        "  }",
    ]
    for scenario, observed in zip(scenarios, checkpoints, strict=True):
        check_expectations(scenario, observed)
        name = scenario["name"]
        if not re.fullmatch(r"[a-z][A-Za-z0-9]+", name):
            raise ValueError(f"Invalid scenario name: {name!r}")
        events = ", ".join(map(literal, scenario["events"]))
        lines.append(f"  run {name}Test = ledgerHistory(List({events})) == List(")
        lines.append(",\n".join(f"    {quint_literal(item)}" for item in observed))
        lines.append("  )")
    return "\n".join([*lines, "}", ""])


def main():
    scenarios = json.loads((HERE / "duty_scenarios.json").read_text(encoding="utf-8"))
    lean = os.environ.get("LEAN", "lean")
    result = subprocess.run(
        [lean, "-DwarningAsError=true", "--run", str(ROOT / "formal/CrossCircleDutiesCases.lean")],
        cwd=ROOT, input=json.dumps([s["events"] for s in scenarios]), text=True,
        stdout=subprocess.PIPE, check=True,
    )
    checkpoints = json.loads(result.stdout)
    with TemporaryDirectory(prefix="halaqa-duties-") as directory:
        target = Path(directory)
        for module in ("cross_circle.qnt", "cross_circle_duties.qnt"):
            shutil.copyfile(HERE / module, target / module)
        runner = target / "cross_circle_duties_replay.qnt"
        runner.write_text(test_source(scenarios, checkpoints), encoding="utf-8")
        subprocess.run(
            [os.environ.get("QUINT", "quint"), "test", str(runner), "--backend=typescript"],
            cwd=ROOT, check=True,
        )
    print(f"Lean and Quint agree on {len(scenarios)} duty traces and {sum(map(len, checkpoints))} attempted steps.")


if __name__ == "__main__":
    main()
