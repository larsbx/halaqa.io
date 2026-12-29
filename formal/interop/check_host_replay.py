#!/usr/bin/env python3
"""Check an independently captured, complete host projection against Lean."""

import argparse
import hashlib
import json
from pathlib import Path
import sys

from replay import check_expectations, lean_checkpoints, lean_result, load_scenarios


def unique_fields(pairs):
    value = {}
    for key, item in pairs:
        if key in value:
            raise ValueError(f"duplicate JSON field {key!r}")
        value[key] = item
    return value


def equal_json(expected, observed, path):
    # Python's value equality would treat a numeric 0 as JSON false.
    if type(expected) is not type(observed):
        raise ValueError(f"{path}: different type")
    if isinstance(expected, dict):
        if expected.keys() != observed.keys():
            raise ValueError(f"{path}: different fields")
        for key in expected:
            equal_json(expected[key], observed[key], f"{path}.{key}")
    elif isinstance(expected, list):
        if len(expected) != len(observed):
            raise ValueError(f"{path}: different length")
        for index, (left, right) in enumerate(zip(expected, observed, strict=True)):
            equal_json(left, right, f"{path}[{index}]")
    elif expected != observed:
        raise ValueError(f"{path}: different value")


def check(capture, scenarios, initial, checkpoints, *, expected_host_revision):
    required = {"format", "hostRevision", "scenarios"}
    if not isinstance(capture, dict) or set(capture) != required:
        raise ValueError("capture must contain format, hostRevision, and scenarios")
    if capture["format"] != "halaqa.cross-circle.capture/1":
        raise ValueError("unsupported capture format")
    revision = capture["hostRevision"]
    if not expected_host_revision.strip() or revision != expected_host_revision:
        raise ValueError("capture hostRevision differs from the trusted host revision")
    observed = capture["scenarios"]
    if not isinstance(observed, list) or len(observed) != len(scenarios):
        raise ValueError("expected a complete ordered capture of the fixed scenario set")
    for fixture, trace, expected in zip(scenarios, observed, checkpoints, strict=True):
        name = fixture["name"]
        check_expectations(fixture, expected)
        projected = {
            "name": name,
            "initial": initial,
            "steps": [
                {"event": event, **state}
                for event, state in zip(fixture["events"], expected, strict=True)
            ],
        }
        equal_json(projected, trace, name)


def read_capture(path, *, expected_capture_sha256):
    raw = path.read_bytes()
    if hashlib.sha256(raw).hexdigest() != expected_capture_sha256:
        raise ValueError("capture SHA-256 differs from the trusted capture digest")
    return json.loads(raw.decode("utf-8"), object_pairs_hook=unique_fields)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("capture", type=Path)
    parser.add_argument("--expected-host-revision", required=True)
    parser.add_argument("--expected-capture-sha256", required=True)
    args = parser.parse_args()
    try:
        capture = read_capture(args.capture, expected_capture_sha256=args.expected_capture_sha256)
        scenarios = load_scenarios()
        checkpoints = lean_checkpoints(scenarios)
        check(capture, scenarios, lean_result("--initial"), checkpoints,
              expected_host_revision=args.expected_host_revision)
    except (OSError, ValueError) as error:
        print(f"Capture refused: {error}", file=sys.stderr)
        return 1
    print(f"Capture matches Lean on {len(scenarios)} traces and {sum(map(len, checkpoints))} attempted steps.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
