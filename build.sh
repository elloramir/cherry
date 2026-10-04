#!/bin/sh
set -e

CC="${CC:-cc}"
CFLAGS="${CFLAGS:--std=c99 -Wall -Wextra}"

OUT=cherry
SRC=src/cherry_main.c

RT=cherry-rt
RT_SRC=src/runtime/cherry_rt.c
RT_CFLAGS="-std=c99 -w -Isrc/runtime"

case "$1" in
  clean)
    rm -f "$OUT" "$RT"
    ;;
  rt)
    $CC $RT_CFLAGS -o "$RT" "$RT_SRC" -lm
    ;;
  run)
    shift
    $CC $CFLAGS -o "$OUT" "$SRC"
    exec ./"$OUT" "$@"
    ;;
  *)
    $CC $CFLAGS -o "$OUT" "$SRC"
    ;;
esac
