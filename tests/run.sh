#!/bin/sh
# Compile, validate and run every test. Expects ./cherry and ./cherry-rt built.
set -e

ROOT=$(cd "$(dirname "$0")/.." && pwd)
CHERRY="$ROOT/cherry"
RT="$ROOT/cherry-rt"
WAT2WASM=${WAT2WASM:-}
OUT=$(mktemp -d)
fail=0

for f in "$ROOT"/tests/*.as; do
  name=$(basename "$f")
  [ "$name" = "errors.as" ] && continue
  if ! "$CHERRY" "$f" -o "$OUT/t.wasm" 2>"$OUT/err"; then
    echo "FAIL(compile) $name"; cat "$OUT/err"; fail=1; continue
  fi
  if ! "$RT" "$OUT/t.wasm" >/dev/null 2>"$OUT/err"; then
    echo "FAIL(run) $name"; cat "$OUT/err"; fail=1; continue
  fi
  echo "ok $name"
done

if ! "$CHERRY" "$ROOT/tests/errors.as" >/dev/null 2>&1; then
  echo "ok errors.as (rejected)"
else
  echo "FAIL errors.as (should be rejected)"; fail=1
fi

rm -rf "$OUT"
exit $fail
