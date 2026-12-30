#!/bin/sh
# Writes the circuits the site draws, and their test fixture, from the proofs.
#   LEAN=path/to/lean formal/circuits.sh           write them
#   LEAN=path/to/lean formal/circuits.sh --check   fail if they are out of date
set -eu
cd "$(dirname "$0")/.."
lean=${LEAN:-lean}
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
"$lean" -DwarningAsError=true -o "$out/ContextAlgebra.olean" formal/ContextAlgebra.lean
export LEAN_PATH="$out"
for part in nets:public/src/circuits/nets.js frames:tests/fixtures/circuit-frames.json; do
  "$lean" -DwarningAsError=true --run formal/ContextCircuits.lean "${part%%:*}" > "$out/part"
  if [ "${1:-}" = --check ]; then cmp "$out/part" "${part#*:}"
  else mkdir -p "$(dirname "${part#*:}")" && cp "$out/part" "${part#*:}"; fi
done
