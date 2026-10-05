#!/bin/sh
# Compile, validate and run every test. Expects ./cherry built.
set -e

ROOT=$(cd "$(dirname "$0")" && pwd)
cd "$ROOT"
CHERRY="$ROOT/bin/cherry"
RT="$ROOT/bin/cherry"
OUT=$(mktemp -d)
fail=0

for f in "$ROOT"/tests/*.as "$ROOT"/tests/valid/*.as "$ROOT"/tests/errors/*.as; do
  name=$(basename "$f")
  [ "$name" = "errors.as" ] && continue
  want=$(sed -n 's|^// error: ||p' "$f")
  if [ -n "$want" ]; then
    # Compile-error test: must be rejected, and every expected message must appear.
    if "$CHERRY" -q "$f" -o "$OUT/t.wasm" 2>"$OUT/err"; then
      echo "FAIL(compile) $name (should be rejected)"; fail=1
    else
      miss=0
      printf '%s\n' "$want" | while IFS= read -r line; do
        grep -qF -- "$line" "$OUT/err" || { echo "FAIL(message) $name: $line"; cat "$OUT/err"; exit 1; }
      done || miss=1
      if [ "$miss" -eq 1 ]; then fail=1; else echo "ok $name (rejected)"; fi
    fi
    continue
  fi
  if ! "$CHERRY" -q "$f" -o "$OUT/t.wasm" 2>"$OUT/err"; then
    echo "FAIL(compile) $name"; cat "$OUT/err"; fail=1; continue
  fi
  should_fail=0
  [ -f "${f%.as}.fail" ] && should_fail=1
  if "$RT" "$OUT/t.wasm" >"$OUT/out" 2>"$OUT/err"; then
    rc=0
  else
    rc=$?
  fi
  if [ "$should_fail" -eq 1 ] && [ "$rc" -eq 0 ]; then
    echo "FAIL(run) $name (expected runtime failure)"; fail=1; continue
  fi
  if [ "$should_fail" -eq 0 ] && [ "$rc" -ne 0 ]; then
    echo "FAIL(run) $name"; cat "$OUT/err"; fail=1; continue
  fi
  expected="${f%.as}.out"
  if [ -f "$expected" ] && ! diff -u "$expected" "$OUT/out"; then
    echo "FAIL(output) $name"; fail=1; continue
  fi
  echo "ok $name"
done

if ! "$CHERRY" -q "$ROOT/tests/errors.as" >/dev/null 2>&1; then
  echo "ok errors.as (rejected)"
else
  echo "FAIL errors.as (should be rejected)"; fail=1
fi

rm -rf "$OUT"
exit $fail
