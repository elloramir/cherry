#!/bin/sh
set -e

CC="${CC:-cc}"
CFLAGS="${CFLAGS:--std=c99 -Wall -Wextra}"

OUT=cherry
SRC=src/cherry_main.c
LIB_INC=src/cherry_lib.inc

RT=cherry-rt
RT_SRC=src/runtime/desktop/desktop_main.c
RT_CFLAGS="-std=c99 -w -Isrc/runtime/desktop -Isrc/runtime/desktop/sokol"
RT_LIBS="-lm -lpthread -ldl -lX11 -lXi -lXcursor -lGL"

gen_lib() {
  tmp=$(mktemp)
  find src/lib -name '*.as' | sort | while read -r f; do cat "$f"; printf '\n'; done > "$tmp"
  printf '\0' >> "$tmp"
  xxd -i -n cherry_lib_src < "$tmp" > "$LIB_INC"
  rm -f "$tmp"
}

build_cherry() {
  gen_lib
  $CC $CFLAGS -o "$OUT" "$SRC"
}

case "$1" in
  clean)
    rm -f "$OUT" "$RT" "$LIB_INC"
    ;;
  rt)
    $CC $RT_CFLAGS -o "$RT" "$RT_SRC" $RT_LIBS
    ;;
  run)
    shift
    build_cherry
    exec ./"$OUT" "$@"
    ;;
  *)
    build_cherry
    ;;
esac
