"""Check the recognition projection from Replay.lean against verified fixture bytes."""
import sys

import json

import publisher as w
from test_publisher import copies, pin, wire


def compare(lines):
    other = json.loads(copies["rotated"])["public_key"]
    rows = [
        ("matching", pin, 1250), ("missing", None, 1250),
        ("silent", pin | {"pro": False}, 1250),
        ("denied", pin | {"pro": False, "con": True}, 1250),
        ("conflict", pin | {"con": True}, 1250),
        ("rotation", pin | {"public_key": other}, 1250),
        ("epoch", pin | {"epoch": 5}, 1250),
        ("revoked", pin | {"revoked": True}, 1250),
        ("staleRevoked", pin | {"revoked": True}, 1500),
        ("stale", pin, 1500), ("beforeCheck", pin, 1199), ("atCheck", pin, 1200),
        ("expired", pin | {"valid_until": 1250}, 1250),
        ("predatesKey", pin | {"valid_from": 1101}, 1250),
        ("future", pin | {"checked_at": 900}, 1099),
    ]
    expected = [name + " " + w.inspect_copy(wire, policy, t)["ownership"] for name, policy, t in rows]
    if lines != expected:
        raise ValueError(f"Lean returned {lines!r}, Python expected {expected!r}")
    print(*lines, sep="\n")
    print(f"{len(rows)} recognition cases agree")


if __name__ == "__main__":
    compare(sys.stdin.read().splitlines())
