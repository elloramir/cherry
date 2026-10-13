/*
** Copyright (c) 2026 Elloramir
**
** Permission is hereby granted, free of charge, to any person obtaining a copy
** of this software and associated documentation files (the "Software"), to
** deal in the Software without restriction, including without limitation the
** rights to use, copy, modify, merge, publish, distribute, sublicense, and/or
** sell copies of the Software, and to permit persons to whom the Software is
** furnished to do so, subject to the following conditions:
**
** The above copyright notice and this permission notice shall be included in
** all copies or substantial portions of the Software.
**
** THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
** IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
** FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
** AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
** LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
** FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS
** IN THE SOFTWARE.
*/

/* The compiler as a libFuzzer target: each input is compiled in this process, and it must compile or print its errors, never crash, hang or
** touch memory it does not own. The compiler is the one of source/, included here, so it needs no X11 and no window.
**
**   tests/fuzz/fuzz.sh fuzz [libFuzzer options] [dir-or-file...]
**   tests/fuzz/fuzz.sh check file.as     compiles one file, with what the sanitizers say, to see what a crash is */

#define _POSIX_C_SOURCE 200809L

#include <stdint.h>
#include <unistd.h>
#include "../../source/common/cherry_array.c"
#include "../../source/common/cherry_arena.c"
#include "../../source/common/cherry_string.c"
#include "../../source/common/cherry_file.c"
#include "../../source/cherry_lexer.c"
#include "../../source/cherry_ast.c"
#include "../../source/cherry_walk.c"
#include "../../source/cherry_parser.c"
#include "../../source/sema/cherry_sema.c"
#include "../../source/sema/cherry_sema_types.c"
#include "../../source/sema/cherry_sema_scope.c"
#include "../../source/sema/cherry_sema_member.c"
#include "../../source/sema/cherry_sema_decl.c"
#include "../../source/sema/cherry_sema_expr.c"
#include "../../source/sema/cherry_sema_layout.c"
#include "../../source/cherry_wasm.c"
#include "../../source/codegen/cherry_cg.c"
#include "../../source/codegen/cherry_cg_emit.c"
#include "../../source/codegen/cherry_cg_runtime.c"
#include "../../source/codegen/cherry_cg_closure.c"
#include "../../source/codegen/cherry_cg_expr.c"
#include "../../source/codegen/cherry_cg_stmt.c"
#include "../../source/codegen/cherry_cg_inline.c"
#include "../../source/codegen/cherry_cg_entry.c"
#include "../../source/cherry_compiler.c"

static const Cherry_TargetCallback fuzz_callbacks[] = {
  { "dispatchInit" }, { "dispatchFrame" }, { "dispatchEvent" }, { "dispatchClose" },
  { "dispatchResize" }, { "dispatchFocus" }, { "dispatchCloseRequest" }, { "dispatchDrop" }
};

static const Cherry_Target fuzz_target = {
  .base_class = "Window",
  .dispatcher_export = "__cherry_dispatch_callback",
  .callbacks = fuzz_callbacks,
  .callback_count = sizeof(fuzz_callbacks) / sizeof(*fuzz_callbacks)
};

static char input_path[4096];

/* The compiler takes a path, and prints its errors with the stderr of C: that one goes to /dev/null, while the file descriptor 2 stays for
** what libFuzzer and the sanitizers report. */
static int compile_file(const char *path) {
  Arena arena;
  Node *root;
  int errors = 0;
  size_t size = 0;
  unsigned char *wasm;
  cherry_frontend(&arena, &root, path, 0, NULL, &errors);
  if (!errors) {
    wasm = codegen_build(&arena, root, path, &size, &errors, &fuzz_target);
    free(wasm);
  }
  return errors != 0;
}

int LLVMFuzzerInitialize(int *argc, char ***argv) {
  FILE *null = fopen("/dev/null", "w");
  if (null) { stderr = null; }
  snprintf(input_path, sizeof input_path, "%s/cherry-fuzz-%d.as", getenv("TMPDIR") ? getenv("TMPDIR") : "/tmp", (int) getpid());
  return 0;
}

int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
  FILE *f = fopen(input_path, "wb");
  if (!f) { return 0; }
  fwrite(data, 1, size, f);
  fclose(f);
  compile_file(input_path);
  return 0;
}
