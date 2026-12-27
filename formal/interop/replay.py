#!/usr/bin/env python3
"""Compare the Lean and Quint pilot at every step of the same trace fixtures."""

import json
import os
from pathlib import Path
import re
import shutil
import subprocess
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
ENUM_FIELDS = {"epoch", "transport", "act", "duty", "priorDuty"}
PREPARE = {"PrepareSummary": "Prepare(Summary)", "PrepareFull": "Prepare(Full)"}


def quint_literal(value, field=None):
    if field == "planSlot":
        return "NoPlan" if value is None else f"Planned({quint_literal(value)})"
    if isinstance(value, dict):
        fields = []
        for key, item in value.items():
            # State holds an optional plan. A receipt holds a concrete plan.
            item_type = "planSlot" if key == "plan" and "transport" in value else key
            fields.append(f"{key}: {quint_literal(item, item_type)}")
        return "{ " + ", ".join(fields) + " }"
    if isinstance(value, list):
        return "List(" + ", ".join(quint_literal(item) for item in value) + ")"
    if field in ENUM_FIELDS:
        if not isinstance(value, str) or not re.fullmatch(r"[A-Z][A-Za-z]+", value):
            raise ValueError(f"Invalid Quint variant for {field}: {value!r}")
        return value
    return json.dumps(value)


def check_expectations(scenario, checkpoints):
    if len(checkpoints) != len(scenario["events"]):
        raise ValueError(f"{scenario['name']}: replay omitted an attempted step")
    refused = [index for index, item in enumerate(checkpoints, start=1) if not item["accepted"]]
    if refused != scenario["refused"]:
        raise ValueError(f"{scenario['name']}: refused steps {refused}, expected {scenario['refused']}")
    final = checkpoints[-1]
    actual = {
        **final["state"],
        "status": final["status"],
        "summaryAuth": final["summaryAuth"],
        "fullAuth": final["fullAuth"],
        "receiptEpochs": [r["atCommit"]["epoch"] for r in final["state"]["receipts"]],
    }
    for field, value in scenario["final"].items():
        if actual[field] != value:
            raise ValueError(f"{scenario['name']}: {field} is {actual[field]!r}, expected {value!r}")


def test_source(scenarios, checkpoints):
    definitions = [
        "module cross_circle_replay {",
        '  import cross_circle.* from "./cross_circle"',
        "  type Checkpoint = { accepted: bool, state: State, status: str, summaryAuth: str, fullAuth: str }",
        "  pure def trace(events: List[Event]): List[Checkpoint] = {",
        "    val empty = { state: initial, checkpoints: List() }",
        "    events.foldl(empty, (acc, event) => {",
        "      val result = attempt(acc.state, event)",
        "      { state: result.state, checkpoints: acc.checkpoints.append({",
        "        accepted: result.accepted, state: result.state,",
        "        status: evidenceStatus(snapshot(result.state)),",
        "        summaryAuth: authorize(result.state, Summary),",
        "        fullAuth: authorize(result.state, Full)",
        "      }) }",
        "    }).checkpoints",
        "  }",
    ]
    for scenario, expected in zip(scenarios, checkpoints, strict=True):
        check_expectations(scenario, expected)
        event_names = "List(" + ", ".join(PREPARE.get(e, e) for e in scenario["events"]) + ")"
        definitions.append(f"  run {scenario['name']}Test = trace({event_names}) == {quint_literal(expected)}")
    return "\n".join([*definitions, "}", ""])


def lean_result(*args, given=None):
    lean = os.environ.get("LEAN", "lean")
    result = subprocess.run(
        [lean, "-DwarningAsError=true", "--run", str(ROOT / "formal/CrossCircleCases.lean"), *args],
        cwd=ROOT, input=given, text=True, stdout=subprocess.PIPE, check=True
    )
    return json.loads(result.stdout)


def load_scenarios():
    return json.loads((HERE / "scenarios.json").read_text(encoding="utf-8"))


def lean_checkpoints(scenarios):
    return lean_result(given=json.dumps([s["events"] for s in scenarios]))


def main():
    scenarios = load_scenarios()
    quint = os.environ.get("QUINT", "quint")
    checkpoints = lean_checkpoints(scenarios)
    with TemporaryDirectory(prefix="halaqa-replay-") as directory:
        target = Path(directory)
        shutil.copyfile(HERE / "cross_circle.qnt", target / "cross_circle.qnt")
        runner = target / "cross_circle_replay.qnt"
        runner.write_text(test_source(scenarios, checkpoints), encoding="utf-8")
        subprocess.run([quint, "test", str(runner), "--backend=typescript"], cwd=ROOT, check=True)
    print(f"Lean and Quint agree on {len(scenarios)} traces and {sum(map(len, checkpoints))} attempted steps.")


if __name__ == "__main__":
    main()
