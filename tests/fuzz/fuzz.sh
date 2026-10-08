#!/bin/sh
# Fuzzing of the compiler: mutate.c breaks programs and looks for crashes; generate.c writes programs that cherry and node must print alike.
#   tests/fuzz/fuzz.sh mutate [-n runs] [-j workers] [-s seed] [-t seconds] [-o dir] [-m kept] [dir-or-file...]
#   tests/fuzz/fuzz.sh check file.as
#   tests/fuzz/fuzz.sh compare [count] [first-seed] [small]
set -e
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
OUT=${TMPDIR:-/tmp}/cherry-fuzz
mkdir -p "$OUT"

# The mutation fuzzer is built with the address sanitizer; SAN=address,undefined adds the undefined behavior checks (and is slower).
build_mutate() {
  if [ ! -f "$ROOT/source/cherry_lib.inc" ] || [ -n "$(find "$ROOT/source/library" -name '*.as' -newer "$ROOT/source/cherry_lib.inc" | head -1)" ]; then
    "$ROOT/build.sh"
  fi
  ${CC:-cc} -std=c99 -g -O2 -w -fsanitize="${SAN:-address}" -fno-sanitize-recover=undefined -I"$ROOT/source" \
    -o "$OUT/mutate" "$ROOT/tests/fuzz/mutate.c" -lm
  export ASAN_OPTIONS=exitcode=99:abort_on_error=0:detect_leaks=0:allocator_may_return_null=1
  export UBSAN_OPTIONS=halt_on_error=1:exitcode=98
}

mutate() {
  build_mutate
  options=
  sources=
  while [ $# -gt 0 ]; do
    case "$1" in
      -n|-j|-s|-t|-o|-m) options="$options $1 $2"; shift 2 ;;
      *) sources="$sources $1"; shift ;;
    esac
  done
  [ -n "$sources" ] || sources="$ROOT/tests/cherry/run $ROOT/tests/cherry/errors $ROOT/tests/cherry/programs $ROOT/examples"
  case "$options" in *" -o "*) ;; *) options="$options -o $OUT/found" ;; esac
  # shellcheck disable=SC2086
  exec nice "$OUT/mutate" $options $sources
}

check() {
  build_mutate
  [ -n "$1" ] || { echo "usage: fuzz.sh check file.as" >&2; exit 2; }
  exec "$OUT/mutate" -c "$1"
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
  mutate) mutate "$@" ;;
  check) check "$@" ;;
  compare) compare "$@" ;;
  *) echo "usage: fuzz.sh mutate|check|compare ..." >&2; exit 2 ;;
esac
