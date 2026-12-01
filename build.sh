#!/bin/sh
set -e

CC="${CC:-cc}"
CFLAGS="${CFLAGS:--std=c99 -O3 -w -fomit-frame-pointer}"

BIN=bin
OUT=$BIN/cherry
SRC=source/cherry_cli.c
LIB_INC=source/cherry_lib.inc

INCS="-Isource/runtime/desktop -Isource/runtime/desktop/sokol"

# The system the binary is for: this one, or windows (cross-compiled with MinGW-w64 from Linux or macOS).
# A cherry binary is the compiler and the runtime in one; `cherry build --target=desktop --platform=X` makes a game from the one
# for X, which is looked for in bin/runtime/ (./build.sh windows puts it there).
case "$(uname -s)" in
  Darwin) HOST=macos ;;
  MINGW*|MSYS*|CYGWIN*) HOST=windows ;;
  *) HOST=linux ;;
esac

libs_for() {
  case "$1" in
    linux)   echo "-lm -lpthread -ldl -lX11 -lXi -lXcursor -lEGL -lGLESv2 -lasound" ;;
    windows) echo "-static -lkernel32 -luser32 -lshell32 -lgdi32 -lole32 -lopengl32 -lwinmm -ldwmapi" ;;
    macos)   echo "-framework Cocoa -framework QuartzCore -framework OpenGL -framework AudioToolbox" ;;
  esac
}

# xxd_array <name> <file>: the file as a C array called <name>. Old xxd has no -n, but names the array after the file it reads.
xxd_array() {
  d=$(mktemp -d)
  cp "$2" "$d/$1"
  (cd "$d" && xxd -i "$1")
  rm -rf "$d"
}

gen_lib() {
  tmp=$(mktemp)
  # the license header of each file is not embedded in the compiler
  find source/library -name '*.as' | sort | while read -r f; do
    awk 'BEGIN { body = 0 } body { print; next } /^\*\// { body = 1 }' "$f"
    printf '\n'
  done > "$tmp"
  printf '\0' >> "$tmp"
  xxd_array cherry_lib_src "$tmp" > "$LIB_INC"
  rm -f "$tmp"
}

gen_web() {
  dir=source/runtime/web
  sh "$dir/bundle.sh" > "$dir/cherry_web.js"
  xxd_array cherry_web_js "$dir/cherry_web.js" > "$dir/cherry_web_js.inc"
  xxd_array cherry_web_html "$dir/index.html" > "$dir/cherry_web_html.inc"
}

# compile_for <platform> <compiler> <output> [extra flags]
# The program is one translation unit; on macOS sokol's implementation is Objective-C, compiled on its own and linked in.
compile_for() {
  plat=$1; cc=$2; out=$3; shift 3
  objs=""
  if [ "$plat" = macos ]; then
    objs="$BIN/sokol-macos.o"
    $cc -x objective-c -O3 -w "$@" -DCHERRY_SOKOL_IMPL -DSOKOL_NO_ENTRY $INCS -c source/runtime/desktop/sokol/sokol.c -o "$objs"
  fi
  $cc $CFLAGS "$@" $INCS -o "$out" "$SRC" $objs $(libs_for "$plat")
}

build_cherry() {
  mkdir -p "$BIN"
  gen_lib
  gen_web
  case "$HOST" in
    windows) compile_for windows "$CC" "$OUT.exe" ;;
    macos)   compile_for macos "$CC" "$OUT" -arch x86_64 -arch arm64 -mmacosx-version-min=10.13 ;;
    *)       compile_for linux "$CC" "$OUT" ;;
  esac
}

# The Windows runtime, cross-compiled: MINGW_CC names the compiler (x86_64-w64-mingw32-gcc or -clang, whichever is on the PATH).
build_windows() {
  mingw="${MINGW_CC:-}"
  if [ -z "$mingw" ]; then
    for c in x86_64-w64-mingw32-gcc x86_64-w64-mingw32-clang; do
      if command -v "$c" >/dev/null 2>&1; then mingw=$c; break; fi
    done
  fi
  if [ -z "$mingw" ]; then
    echo "no MinGW-w64 compiler: install mingw-w64 (or llvm-mingw) or set MINGW_CC" >&2
    exit 1
  fi
  mkdir -p "$BIN/runtime"
  gen_lib
  gen_web
  compile_for windows "$mingw" "$BIN/runtime/cherry-windows.exe"
  echo "built $BIN/runtime/cherry-windows.exe"
}

case "$1" in
  run)
    shift
    build_cherry
    exec ./"$OUT" "$@"
    ;;
  windows)
    build_windows
    ;;
  *)
    build_cherry
    ;;
esac
