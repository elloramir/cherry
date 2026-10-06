#!/bin/sh
# Compile, validate and run every test. Expects bin/cherry built.
set -e

ROOT=$(cd "$(dirname "$0")" && pwd)
cd "$ROOT"
CHERRY="$ROOT/bin/cherry"
OUT=$(mktemp -d)
trap 'rm -rf "$OUT"' EXIT
fail=0
passed=0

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

for d in $(ls -d tests/cherry/projects/*/ | sort); do
  name=${d#tests/}
  want=$(sed -n 's|^// error: ||p' "$d/Main.as")
  if [ -n "$want" ]; then
    if "$CHERRY" -q "$d" -o "$OUT/t.wasm" 2>"$OUT/err"; then
      echo "FAIL(compile) $name (should be rejected)"; fail=1; continue
    fi
    if ! grep -qF -- "$want" "$OUT/err"; then echo "FAIL(message) $name: $want"; cat "$OUT/err"; fail=1; continue; fi
    passed=$((passed + 1))
    continue
  fi
  if ! "$CHERRY" -q "$d" -o "$OUT/t.wasm" 2>"$OUT/err"; then
    echo "FAIL(compile) $name"; cat "$OUT/err"; fail=1; continue
  fi
  if ! "$CHERRY" "$OUT/t.wasm" >"$OUT/out" 2>"$OUT/err"; then
    echo "FAIL(run) $name"; cat "$OUT/err"; fail=1; continue
  fi
  passed=$((passed + 1))
done

f=tests/cherry/projects/imports_basic/Main.as
if "$CHERRY" -q "$f" -o "$OUT/t.wasm" 2>"$OUT/err" || ! grep -qF "to import local files run the program as a folder" "$OUT/err"; then
  echo "FAIL(message) $f run as a single file"; cat "$OUT/err"; fail=1
else
  passed=$((passed + 1))
fi

echo "$passed passed"
exit $fail
