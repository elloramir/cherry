#!/bin/sh
set -e

CC="${CC:-cc}"
CFLAGS="${CFLAGS:--std=c99 -Wall -Wextra}"

OUT=cherry
SRC=src/cherry_main.c

case "$1" in
  clean)
    rm -f "$OUT"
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
