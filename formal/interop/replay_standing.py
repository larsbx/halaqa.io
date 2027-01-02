"""Pin key outcomes independently, then compare every Lean and Quint checkpoint."""
import json
import os
from pathlib import Path
import shutil
import subprocess
from tempfile import TemporaryDirectory

from replay import HERE, ROOT, quint_literal

# name, synthetic policy/evidence variant, events, last result, last standing
CASES = [
    ("first", "open", "accept", "permit", "permit"),
    ("mismatch", "open", "mismatch", "outOfScope", "outOfScope"),
    ("wrongCharter", "wrongCharter", "accept", "outOfScope", "outOfScope"),
    ("outsider", "open", "outsider", "deny", "outOfScope"),
    ("unsigned", "unsigned", "accept", "unresolved", "outOfScope"),
    ("silent", "noDefault", "accept", "unresolved", "outOfScope"),
    ("explicit", "noDefault", "againstEnd accept", "permit", "permit"),
    ("disputed", "open", "contest accept", "conflict", "outOfScope"),
    ("withdrawBefore", "open", "withdrawAccept accept", "deny", "outOfScope"),
    ("withdrawAfter", "open", "accept withdrawAccept", "permit", "deny"),
    ("wrongRole", "open", "accept wrongRole", "deny", "permit"),
    ("wrongGround", "open", "accept wrongGround", "deny", "permit"),
    ("otherTarget", "open", "accept otherTarget", "outOfScope", "permit"),
    ("unsignedOrder", "unsignedOrder", "accept close", "unresolved", "permit"),
    ("dispute", "dispute", "accept close", "conflict", "permit"),
    ("lostEnd", "open", "accept withdrawEnd close", "deny", "permit"),
    ("leave", "open", "accept leave", "permit", "deny"),
    ("proxy", "open", "accept proxyLeave", "deny", "permit"),
    ("noLeave", "noLeave", "accept leave", "deny", "permit"),
    ("final", "open", "accept close close withdrawEnd", "permit", "deny"),
    ("noRevival", "open", "accept close againstEnd", "permit", "conflict"),
    ("staleOrder", "open", "accept rotate close", "outOfScope", "outOfScope"),
    ("staleOffer", "open", "rotate accept", "outOfScope", "outOfScope"),
    ("reSigned", "open", "accept close repeat", "deny", "deny"),
    ("newTerms", "open", "accept leave sameEpoch", "permit", "permit"),
    ("noEnding", "open", "accept rotate return", "unresolved", "outOfScope"),
    ("noBypass", "open", "accept close rotate bypass", "outOfScope", "outOfScope"),
    ("noPredecessor", "open", "rotate return", "outOfScope", "outOfScope"),
    ("closed", "closed", "accept close rotate return", "deny", "outOfScope"),
    ("noRole", "noRole", "accept close rotate return", "deny", "outOfScope"),
    ("badKey", "badKey", "accept close rotate return", "unresolved", "outOfScope"),
    ("missingLink", "missingLink", "accept close rotate return", "unresolved", "outOfScope"),
    ("oldGrant", "oldGrant", "accept close rotate return", "unresolved", "outOfScope"),
    ("disputedEnd", "open", "accept close againstEnd rotate return", "conflict", "outOfScope"),
    ("lostReturn", "open", "accept close rotate withdrawReturn return", "deny", "outOfScope"),
    ("returned", "open", "accept close rotate return", "permit", "permit"),
    ("lostAfter", "open", "accept close rotate return withdrawReturn", "permit", "deny"),
    ("oldOrder", "open", "accept close rotate return close", "outOfScope", "permit"),
    ("newOrder", "open", "accept close rotate return closeNew", "permit", "deny"),
    ("remoteEnd", "open", "accept partition remoteClose recover", "permit", "deny"),
    ("remoteLoss", "open", "accept partition remoteWithdraw recover", "permit", "deny"),
    ("remoteClash", "open", "accept partition remoteClose againstEnd recover", "permit", "conflict"),
    ("localEnd", "open", "accept partition close recover", "permit", "deny"),
    ("duplicate", "open", "accept partition remoteClose recover partition recover", "permit", "deny"),
    ("recoveredReturn", "open", "accept partition remoteClose recover rotate return", "permit", "permit"),
    ("recoveredConflict", "open", "accept partition remoteContest recover", "permit", "conflict"),
    ("competing", "open", "partition accept remoteOther recover", "conflict", "conflict"),
    ("oldWithdrawal", "open", "accept close withdrawAccept rotate return", "permit", "permit"),
    ("differentLog", "open", "partition accept recover close", "conflict", "conflict"),
]


def check(name, events, rows, result, standing):
    if len(rows) != len(events) or (rows[-1]["result"], rows[-1]["standing"]) != (result, standing):
        raise ValueError(f"{name}: unexpected checkpoints {rows}")
    prior = []
    for event, row in zip(events, rows, strict=True):
        if row["result"] != "permit" and row["history"] != prior:
            raise ValueError(f"{name}: refused {event} changed history")
        if event in ("remoteClose", "remoteWithdraw", "remoteContest") and row["standing"] != "permit":
            raise ValueError(f"{name}: unseen evidence changed local standing")
        if event == "return" and row["result"] == "permit":
            if row["history"] != [21, 11] or not row["ended"] or row["endedNew"]:
                raise ValueError(f"{name}: return lost the old ending or reused its identity")
        if event == "remoteOther" and row["result"] != "permit":
            raise ValueError(f"{name}: missing competing acceptance")
        if event == "recover" and row["result"] == "conflict" and not row["blocked"]:
            raise ValueError(f"{name}: divergent logs left an active reader")
        prior = row["history"]


def main():
    inputs = [[mode, *events.split()] for _, mode, events, _, _ in CASES]
    lean = subprocess.run(
        [os.environ.get("LEAN", "lean"), "-DwarningAsError=true", "--run",
         "formal/StandingGovernanceCases.lean"],
        cwd=ROOT, input=json.dumps(inputs), text=True, stdout=subprocess.PIPE, check=True,
    )
    traces = json.loads(lean.stdout)
    tests = ["module standing_replay {", '  import standing.* from "./standing"']
    for (name, mode, events, result, standing), rows in zip(CASES, traces, strict=True):
        check(name, events.split(), rows, result, standing)
        tests.append(f'  run {name}Test = trace("{mode}", {quint_literal(events.split())})'
                     f' == {quint_literal(rows)}')
    with TemporaryDirectory() as directory:
        target = Path(directory)
        model = target / "standing.qnt"
        shutil.copyfile(HERE / model.name, model)
        runner = target / "standing_replay.qnt"
        runner.write_text("\n".join([*tests, "}", ""]), encoding="utf-8")
        quint = os.environ.get("QUINT", "quint")
        subprocess.run([quint, "typecheck", str(model)], check=True)
        subprocess.run([quint, "test", str(runner), "--backend=typescript"], check=True)
    print(f"Standing: Lean and Quint agree on {len(traces)} traces, {sum(map(len, traces))} steps.")


if __name__ == "__main__":
    main()
