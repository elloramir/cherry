#!/bin/sh
set -e

CC="${CC:-cc}"
CFLAGS="${CFLAGS:--std=c99 -Wall -Wextra}"

OUT=cherry
SRC=src/cherry_main.c
LIB_INC=src/cherry_lib.inc

RT=cherry-rt
RT_SRC=src/runtime/cherry_rt.c
RT_CFLAGS="-std=c99 -w -Isrc/runtime"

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
    rm -f "$OUT" "$RT" "$LIB_INC" cherry-desktop
    ;;
  rt)
    $CC $RT_CFLAGS -o "$RT" "$RT_SRC" -lm
    ;;
  desktop)
    $CC -O2 -w -Isrc/runtime -Isrc/runtime/sokol \
      -o cherry-desktop src/runtime/cherry_desktop.c \
      -lm -lpthread -ldl -lX11 -lXi -lXcursor -lGL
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
