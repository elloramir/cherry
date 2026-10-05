#!/bin/sh
# Compile, validate and run every test. Expects bin/cherry built; see tests/README.md.
set -e

ROOT=$(cd "$(dirname "$0")" && pwd)
cd "$ROOT"
CHERRY="$ROOT/bin/cherry"
OUT=$(mktemp -d)
trap 'rm -rf "$OUT"' EXIT
fail=0
passed=0

# Compiles and runs a program; returns 0 when both worked.
works() {
  "$CHERRY" -q "$1" -o "$OUT/t.wasm" 2>"$OUT/err" && "$CHERRY" "$OUT/t.wasm" >"$OUT/out" 2>>"$OUT/err"
}

for f in $(find tests/as3 tests/cherry/run tests/cherry/programs tests/cherry/errors -name '*.as' | sort); do
  name=${f#tests/}
  want=$(sed -n 's|^// error: ||p' "$f")
  if [ -n "$want" ]; then
    # compile-error test: it must be rejected, and every expected message must appear
    if "$CHERRY" -q "$f" -o "$OUT/t.wasm" 2>"$OUT/err"; then
      echo "FAIL(compile) $name (should be rejected)"; fail=1; continue
    fi
    missing=$(printf '%s\n' "$want" | while IFS= read -r line; do
      grep -qF -- "$line" "$OUT/err" || { echo "$line"; break; }
    done)
    if [ -n "$missing" ]; then echo "FAIL(message) $name: $missing"; cat "$OUT/err"; fail=1; continue; fi
    passed=$((passed + 1))
    continue
  fi
  if ! "$CHERRY" -q "$f" -o "$OUT/t.wasm" 2>"$OUT/err"; then
    echo "FAIL(compile) $name"; cat "$OUT/err"; fail=1; continue
  fi
  if "$CHERRY" "$OUT/t.wasm" >"$OUT/out" 2>"$OUT/err"; then rc=0; else rc=$?; fi
  if [ -f "${f%.as}.fail" ]; then
    [ "$rc" -ne 0 ] || { echo "FAIL(run) $name (expected runtime failure)"; fail=1; continue; }
  elif [ "$rc" -ne 0 ]; then
    echo "FAIL(run) $name"; cat "$OUT/err"; fail=1; continue
  fi
  if [ -f "${f%.as}.out" ] && ! diff -u "${f%.as}.out" "$OUT/out"; then
    echo "FAIL(output) $name"; fail=1; continue
  fi
  passed=$((passed + 1))
done

# tests/todo holds valid AS3 that Cherry cannot run yet; one that starts to work must move to tests/as3
pending=0
for f in $(find tests/todo -name '*.as' | sort); do
  if works "$f"; then
    echo "FAIL(todo) ${f#tests/} works now: move it to tests/as3"; fail=1
  else
    pending=$((pending + 1))
  fi
done

echo "$passed passed, $pending pending in tests/todo"
exit $fail
