#!/bin/sh
set -e

CC="${CC:-cc}"
CFLAGS="${CFLAGS:--std=c99 -O3 -w -fomit-frame-pointer}"

BIN=bin
OUT=$BIN/cherry
SRC=source/cherry_cli.c
LIB_INC=source/cherry_lib.inc

INCS="-Isource/runtime/desktop -Isource/runtime/desktop/sokol"
LIBS="-lm -lpthread -ldl -lX11 -lXi -lXcursor -lEGL -lGLESv2 -lasound"

gen_lib() {
  tmp=$(mktemp)
  # the license header of each file is not embedded in the compiler
  find source/library -name '*.as' | sort | while read -r f; do
    awk 'BEGIN { body = 0 } body { print; next } /^\*\// { body = 1 }' "$f"
    printf '\n'
  done > "$tmp"
  printf '\0' >> "$tmp"
  xxd -i -n cherry_lib_src < "$tmp" > "$LIB_INC"
  rm -f "$tmp"
}

gen_web() {
  dir=source/runtime/web
  sh "$dir/bundle.sh" > "$dir/cherry_web.js"
  xxd -i -n cherry_web_js "$dir/cherry_web.js" > "$dir/cherry_web_js.inc"
  xxd -i -n cherry_web_html "$dir/index.html" > "$dir/cherry_web_html.inc"
}

build_cherry() {
  mkdir -p "$BIN"
  gen_lib
  gen_web
  $CC $CFLAGS $INCS -o "$OUT" "$SRC" $LIBS
}

case "$1" in
  run)
    shift
    build_cherry
    exec ./"$OUT" "$@"
    ;;
  *)
    build_cherry
    ;;
esac
