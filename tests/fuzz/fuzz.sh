#!/bin/sh
# Fuzzing of the compiler: libfuzzer.c (libFuzzer, needs clang) looks for crashes and hangs; generate.c writes programs that cherry and node must print alike.
#   tests/fuzz/fuzz.sh fuzz [libFuzzer options, e.g. -runs=100000 -jobs=4 -workers=4 -seed=1 -max_total_time=600] [dir-or-file...]
#   tests/fuzz/fuzz.sh check file.as
#   tests/fuzz/fuzz.sh compare [count] [first-seed] [small]
set -e
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
OUT=${TMPDIR:-/tmp}/cherry-fuzz
mkdir -p "$OUT"

# The compiler is fuzzed in process by libFuzzer, so it needs clang; the address sanitizer is on, SAN=address,undefined adds the undefined behavior checks.
build_fuzz() {
  if [ ! -f "$ROOT/source/cherry_lib.inc" ] || [ -n "$(find "$ROOT/source/library" -name '*.as' -newer "$ROOT/source/cherry_lib.inc" | head -1)" ]; then
    "$ROOT/build.sh"
  fi
  ${CLANG:-clang} -std=c99 -g -O1 -w -fsanitize="fuzzer,${SAN:-address}" -fno-sanitize-recover=undefined -I"$ROOT/source" \
    -o "$OUT/libfuzzer" "$ROOT/tests/fuzz/libfuzzer.c" -lm
  export ASAN_OPTIONS=abort_on_error=0:detect_leaks=0:allocator_may_return_null=1
  export UBSAN_OPTIONS=halt_on_error=1
}

# Inputs that crash or hang are kept in $OUT/found as crash-*, timeout-*; the corpus that grows is $OUT/corpus.
fuzz() {
  build_fuzz
  mkdir -p "$OUT/found" "$OUT/corpus"
  seeds=
  options=
  for arg in "$@"; do
    if [ -e "$arg" ] && [ "${arg#-}" = "$arg" ]; then seeds="$seeds $arg"; else options="$options $arg"; fi
  done
  [ -n "$seeds" ] || seeds="$ROOT/tests/cherry/run $ROOT/tests/cherry/errors $ROOT/tests/cherry/programs $ROOT/examples"
  # shellcheck disable=SC2086
  exec "$OUT/libfuzzer" -artifact_prefix="$OUT/found/" -dict="$ROOT/tests/fuzz/cherry.dict" -max_len=65536 -timeout=30 -rss_limit_mb=4096 \
    $options "$OUT/corpus" $seeds
}

check() {
  build_fuzz
  [ -n "$1" ] || { echo "usage: fuzz.sh check file.as" >&2; exit 2; }
  exec "$OUT/libfuzzer" "$@"
}

# Random programs that run in cherry and in node must print the same.
compare() {
  count=${1:-200}
  seed=${2:-1}
  small=$3
  dir=$OUT/compare
  mkdir -p "$dir"
  ${CC:-cc} -std=c99 -O1 -o "$dir/generate" "$ROOT/tests/fuzz/generate.c"
  differ=0
  i=0
  while [ "$i" -lt "$count" ]; do
    s=$((seed + i))
    "$dir/generate" "$s" "$dir/p$s.as" "$dir/p$s.js" $small
    timeout 20 "$ROOT/bin/cherry" run -q "$dir/p$s.as" > "$dir/p$s.cherry" 2>&1 || true
    timeout 20 node "$dir/p$s.js" > "$dir/p$s.node" 2>&1 || true
    if cmp -s "$dir/p$s.cherry" "$dir/p$s.node"; then
      rm -f "$dir/p$s".*
    else
      echo "differs: seed $s ($dir/p$s.as, p$s.cherry, p$s.node)"
      differ=$((differ + 1))
    fi
    i=$((i + 1))
  done
  echo "$count programs, $differ differ"
  [ "$differ" -eq 0 ]
}

command=$1
[ $# -gt 0 ] && shift
case "$command" in
  fuzz) fuzz "$@" ;;
  check) check "$@" ;;
  compare) compare "$@" ;;
  *) echo "usage: fuzz.sh fuzz|check|compare ..." >&2; exit 2 ;;
esac
