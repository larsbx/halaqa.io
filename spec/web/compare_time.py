"""Finite correspondence check. Compare status, floor, both lifecycles and W5 intersections."""
import sys

from test_checkpoint import a, b, replay, edge_replays, root, tag

TAGS = {root: 0, tag("start"): 1, tag("replace"): 2, tag("stop"): 3, tag("beat"): 4, tag("other"): 5}


def life(view, i):
    if i in view.retired:
        target = view.retired[i]
        return "withdrawn" if target is None else "replaced-b" if target == b else "other"
    return "listed" if i in view.listed else "unseen"


def row(name, view):
    return " ".join(map(str, (name, view.status, view.floor.height, TAGS[view.floor.tag], life(view, a), life(view, b),
                              int(a in view.candidates), int(b in view.candidates))))


if __name__ == "__main__":
    lean = sys.stdin.read().splitlines()
    reference = [row(name, v) for name, v in (*replay(), *edge_replays())]
    if lean != reference:
        raise ValueError(f"Lean returned {lean!r}, Python expected {reference!r}")
    print("case status height tag old successor oldCandidate successorCandidate")
    print(*lean, sep="\n")
    print(f"{len(lean)} W6 cases agree")
