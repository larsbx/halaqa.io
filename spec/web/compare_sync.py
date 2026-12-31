"""Compare the finite Lean trace with counts from freshly verified W3 bytes."""
import sys
from test_sync import replay

if __name__ == "__main__":
    actual = sys.stdin.read().splitlines()
    expected = [" ".join(map(str, (label, *values))) for label, values in replay()]
    if actual != expected:
        raise ValueError(f"Lean returned {actual!r}, Python expected {expected!r}")
    print("case reports copies visible blocked")
    print(*actual, sep="\n")
    print(f"{len(actual)} W5 cases agree")
