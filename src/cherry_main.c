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

#include "common/cherry_array.c"
#include "common/cherry_arena.c"
#include "common/cherry_string.c"
#include "common/cherry_argparse.c"
#include "cherry_lexer.c"
#include "cherry_ast.c"
#include "cherry_parser.c"
#include "cherry_sema.c"
#include "cherry_wasm.c"
#include "cherry_codegen.c"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/stat.h>

#include "cherry_lib.inc"

#define AS3C_ARENA_SIZE (8 * 1024 * 1024)
static unsigned char as3c_mem[AS3C_ARENA_SIZE];

#define CHERRY_PATHMAX 4096
static const char *g_argv0 = "cherry";

static int file_exists(const char *path) {
  FILE *f = fopen(path, "rb");
  if (f) { fclose(f); return 1; }
  return 0;
}

static void dirname_of(const char *path, char *out, size_t n) {
  const char *s = strrchr(path, '/');
  if (!s) { snprintf(out, n, "."); return; }
  snprintf(out, n, "%.*s", (int)(s - path), path);
}

static char* readfile(const char *path) {
  FILE *fp = fopen(path, "rb");
  char *buf;
  long size;
  if (!fp) { return NULL; }
  fseek(fp, 0, SEEK_END);
  size = ftell(fp);
  fseek(fp, 0, SEEK_SET);
  buf = malloc((size_t) size + 1);
  if (buf) {
    fread(buf, 1, (size_t) size, fp);
    buf[size] = '\0';
  }
  fclose(fp);
  return buf;
}

static int writefile(const char *path, const unsigned char *data, size_t size) {
  FILE *fp = fopen(path, "wb");
  if (!fp) { return 0; }
  fwrite(data, 1, size, fp);
  fclose(fp);
  return 1;
}

static Node* program_new(Arena *a) {
  return node_new(a, NODE_PROGRAM, 1);
}

static int parse_source(Arena *a, Node *master, const char *src, const char *name, int is_lib) {
  Parser p;
  Node *prog;
  int i;
  parser_init(&p, a, src);
  prog = parser_parse(&p);
  if (!prog) {
    fprintf(stderr, "%s:%d: %s\n", name, p.line, p.error);
    return 0;
  }
  for (i = 0; i < prog->as.program.body.count; i++) {
    prog->as.program.body.items[i]->is_lib = is_lib;
    nodelist_push(a, &master->as.program.body, prog->as.program.body.items[i]);
  }
  return 1;
}

static int parse_file(Arena *a, Node *master, const char *path) {
  char *src = readfile(path);
  int ok;
  if (!src) { fprintf(stderr, "could not open '%s'\n", path); return 0; }
  ok = parse_source(a, master, src, path, 0);
  free(src);
  return ok;
}

static unsigned char* compile_input(const char *input, size_t *out_size, int *errors) {
  Arena arena;
  Node *root;
  *errors = 0;
  arena_init(&arena, as3c_mem, sizeof(as3c_mem));
  root = program_new(&arena);
  if (!parse_source(&arena, root, (const char*) cherry_lib_src, "<cherry>", 1)) {
    *errors = 1;
    return NULL;
  }
  if (!parse_file(&arena, root, input)) {
    *errors = 1;
    return NULL;
  }
  if (sema_run(&arena, root, input)) {
    *errors = 1;
    return NULL;
  }
  return codegen_build(&arena, root, input, out_size, errors);
}

static const char* find_runtime(char *buf, size_t n) {
  char dir[CHERRY_PATHMAX];
  const char *env = getenv("CHERRY_DESKTOP");
  if (env && file_exists(env)) { return env; }
  dirname_of(g_argv0, dir, sizeof dir);
  snprintf(buf, n, "%s/cherry-desktop", dir);
  if (file_exists(buf)) { return buf; }
  snprintf(buf, n, "cherry-desktop");
  return buf;
}

static int cmd_run(unsigned char *wasm, size_t size) {
  char path[CHERRY_PATHMAX], rt[CHERRY_PATHMAX], command[CHERRY_PATHMAX * 3];
  const char *tmp = getenv("TMPDIR");
  if (!tmp) { tmp = "/tmp"; }
  snprintf(path, sizeof path, "%s/cherry_run_%d.wasm", tmp, (int) getpid());
  if (!writefile(path, wasm, size)) {
    fprintf(stderr, "could not write '%s'\n", path);
    return EXIT_FAILURE;
  }
  find_runtime(rt, sizeof rt);
  snprintf(command, sizeof command, "\"%s\" \"%s\"", rt, path);
  if (system(command) != 0) {
    fprintf(stderr, "failed to run '%s' (build it with: sh build.sh desktop)\n", rt);
    remove(path);
    return EXIT_FAILURE;
  }
  remove(path);
  return EXIT_SUCCESS;
}

static int cmd_build(unsigned char *wasm, size_t size, const char *input, const char *output) {
  char out[CHERRY_PATHMAX], rt[CHERRY_PATHMAX], hdir[CHERRY_PATHMAX];
  char hpath[CHERRY_PATHMAX + 32];
  char command[CHERRY_PATHMAX * 8];
  const char *base, *dot, *tmp, *cc, *renv;
  FILE *h;
  size_t i;

  if (output) {
    snprintf(out, sizeof out, "%s", output);
  } else {
    base = strrchr(input, '/');
    base = base ? base + 1 : input;
    snprintf(out, sizeof out, "%s", base);
    dot = strrchr(out, '.');
    if (dot && strcmp(dot, ".as") == 0) { ((char*) dot)[0] = '\0'; }
  }

  renv = getenv("CHERRY_RUNTIME");
  snprintf(rt, sizeof rt, "%s", renv ? renv : "src/runtime");

  tmp = getenv("TMPDIR");
  if (!tmp) { tmp = "/tmp"; }
  snprintf(hdir, sizeof hdir, "%s/cherry_build_%d", tmp, (int) getpid());
  mkdir(hdir, 0700);
  snprintf(hpath, sizeof hpath, "%s/cherry_embed.h", hdir);

  h = fopen(hpath, "w");
  if (!h) { fprintf(stderr, "could not write '%s'\n", hpath); return EXIT_FAILURE; }
  fprintf(h, "static const unsigned char cherry_wasm[] = {");
  for (i = 0; i < size; i++) { fprintf(h, "%s0x%02x", i ? "," : "", wasm[i]); }
  fprintf(h, "};\nstatic const unsigned int cherry_wasm_size = %u;\n", (unsigned) size);
  fclose(h);

  cc = getenv("CC");
  if (!cc) { cc = "cc"; }
  snprintf(command, sizeof command,
    "%s -O2 -w -I%s -I%s/sokol -I%s -DCHERRY_EMBED -o \"%s\" %s/cherry_desktop.c "
    "-lm -lpthread -ldl -lX11 -lXi -lXcursor -lGL",
    cc, rt, rt, hdir, out, rt);

  if (system(command) != 0) {
    fprintf(stderr, "build failed (need the runtime sources at '%s')\n", rt);
    return EXIT_FAILURE;
  }
  printf("built %s\n", out);
  return EXIT_SUCCESS;
}

int main(int argc, char **argv) {
  ArgParse ap;
  const char *cmd;
  const char *input;
  const char *output;
  unsigned char *wasm;
  size_t wasm_size = 0;
  int errors = 0;

  arg_init(&ap, argv[0]);
  ap.description = "cherry: an ActionScript 3 to WebAssembly compiler";
  ap.usage =
    "cherry <file.as> [-o out.wasm]     compile to wasm\n"
    "       cherry run <file.as>               compile and run\n"
    "       cherry build <file.as> [-o game]   build a standalone executable";
  arg_command(&ap, "run", "compile and run in the desktop runtime");
  arg_command(&ap, "build", "build a standalone executable");
  arg_option(&ap, "--output", 'o', 1, "output file (wasm, or executable for build)");
  if (!arg_parse(&ap, argc, argv)) {
    return EXIT_FAILURE;
  }

  cmd = ap.command;
  input = ap.npositionals ? ap.positionals[0] : NULL;
  output = arg_value(&ap, "--output");

  if (!input) {
    arg_usage(&ap);
    return EXIT_FAILURE;
  }

  g_argv0 = argv[0];

  if (!cmd && !output) {
    Arena arena;
    Node *root;
    arena_init(&arena, as3c_mem, sizeof(as3c_mem));
    root = program_new(&arena);
    if (!parse_source(&arena, root, (const char*) cherry_lib_src, "<cherry>", 1)) { return EXIT_FAILURE; }
    if (!parse_file(&arena, root, input)) { return EXIT_FAILURE; }
    if (sema_run(&arena, root, input)) { return EXIT_FAILURE; }
    node_dump(root);
    return EXIT_SUCCESS;
  }

  wasm = compile_input(input, &wasm_size, &errors);
  if (!wasm || errors) {
    if (!wasm) { fprintf(stderr, "%d error(s)\n", errors ? errors : 1); }
    return EXIT_FAILURE;
  }

  if (cmd && strcmp(cmd, "run") == 0) {
    int rc = cmd_run(wasm, wasm_size);
    free(wasm);
    return rc;
  }
  if (cmd && strcmp(cmd, "build") == 0) {
    int rc = cmd_build(wasm, wasm_size, input, output);
    free(wasm);
    return rc;
  }

  if (!writefile(output, wasm, wasm_size)) {
    fprintf(stderr, "could not write '%s'\n", output);
    free(wasm);
    return EXIT_FAILURE;
  }
  free(wasm);
  return EXIT_SUCCESS;
}
