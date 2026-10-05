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
#include "cherry_lexer.c"
#include "cherry_ast.c"
#include "cherry_parser.c"
#include "cherry_sema.c"
#include "cherry_wasm.c"
#include "cherry_codegen.c"
#include "cherry_target.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "cherry_lib.inc"

#define CHERRY_ARENA_SIZE (8 * 1024 * 1024)
static unsigned char cherry_mem[CHERRY_ARENA_SIZE];

static Node* program_new(Arena *a) {
  return node_new(a, NODE_PROGRAM, 1);
}

static char* cherry_readfile(const char *path) {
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
  char *src = cherry_readfile(path);
  int ok;
  if (!src) { fprintf(stderr, "could not open '%s'\n", path); return 0; }
  ok = parse_source(a, master, src, path, 0);
  free(src);
  return ok;
}

/* Parse the builtin library plus the input file and type-check them. */
static void cherry_frontend(Arena *arena, Node **root, const char *input, int *errors) {
  *errors = 0;
  arena_init(arena, cherry_mem, sizeof(cherry_mem));
  *root = program_new(arena);
  if (!parse_source(arena, *root, (const char*) cherry_lib_src, "<cherry>", 1)) { *errors = 1; return; }
  if (!parse_file(arena, *root, input)) { *errors = 1; return; }
  if (sema_run(arena, *root, input)) { *errors = 1; }
}

unsigned char* cherry_compile(const char *input, size_t *out_size, int *errors,
    const Cherry_Target *target) {
  Arena arena;
  Node *root;
  cherry_frontend(&arena, &root, input, errors);
  if (*errors) { return NULL; }
  return codegen_build(&arena, root, input, out_size, errors, target);
}

int cherry_dump(const char *input) {
  Arena arena;
  Node *root;
  int errors;
  cherry_frontend(&arena, &root, input, &errors);
  if (errors) { return 0; }
  node_dump(root);
  return 1;
}
