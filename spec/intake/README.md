# Objective intake

[Draft standard 0.1](../../public/standards/objective-intake-0.1.md) defines
the annotated JSON and its candidate and review outputs. The
[site exposition](../../public/objective-intake.html) explains why the
guarantees are distinct.

From the repository root, run the reference processor with Python 3.10 or newer.

```sh
python3 spec/intake/intake.py spec/intake/fixtures/school-wudu.json \
  --profiles spec/intake/fixtures/profiles.json
python3 spec/intake/test_intake.py
```

For separate source and annotation files, pass the source bundle as the
positional argument and the sidecar with `--annotations`. The output is on
standard output. Validation failures send a diagnostic to standard error
and exit with status 2. The host selects the authoritative catalogue for
the named profile revisions.

Build the Lean model and replay all three wire rule projections with Lean 4.34.1.

```sh
mkdir -p build
export LEAN_PATH="$PWD/build"
for module in ContextAlgebra ObjectiveIntake ObjectiveIntakeCases; do
  lean -DwarningAsError=true -o "build/$module.olean" "formal/$module.lean" || exit
done
lean -DwarningAsError=true --run formal/ObjectiveIntakeCases.lean > build/intake-cases.json
python3 spec/intake/test_intake.py --lean-cases < build/intake-cases.json
```

Replay compares clause identity, exact scope, objective IDs, concern roles,
authority references and deontic fields. The fixtures use synthetic profiles.
The School Ops deployment still needs an authoritative consent source and a
transaction-level order for withdrawal and delivery. The wuḍūʾ examples test
the distinctions among observations and route ambiguous cases for review.
