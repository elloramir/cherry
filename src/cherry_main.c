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

#include <stdio.h>
#include <stdlib.h>

#define AS3C_ARENA_SIZE (4 * 1024 * 1024)
static unsigned char as3c_mem[AS3C_ARENA_SIZE];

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

int main(int argc, char **argv) {
  Arena arena;
  Parser parser;
  Node *root;
  const char *input = NULL;
  const char *output = NULL;
  int errors;
  int i;
  char *src;

  for (i = 1; i < argc; i++) {
    if (strcmp(argv[i], "-o") == 0 && i + 1 < argc) {
      output = argv[++i];
    } else {
      input = argv[i];
    }
  }

  if (!input) {
    fprintf(stderr, "usage: %s <file.as> [-o out.wasm]\n", argv[0]);
    return EXIT_FAILURE;
  }

  src = readfile(input);
  if (!src) {
    fprintf(stderr, "could not open '%s'\n", input);
    return EXIT_FAILURE;
  }

  arena_init(&arena, as3c_mem, sizeof(as3c_mem));
  parser_init(&parser, &arena, src);
  root = parser_parse(&parser);
  if (!root) {
    fprintf(stderr, "%s:%d: %s\n", input, parser.line, parser.error);
    free(src);
    return EXIT_FAILURE;
  }

  errors = sema_run(&arena, root, input);
  if (errors) {
    fprintf(stderr, "%d error(s)\n", errors);
    free(src);
    return EXIT_FAILURE;
  }

  if (output) {
    size_t wasm_size;
    unsigned char *wasm = codegen_build(&arena, root, input, &wasm_size, &errors);
    if (errors) {
      fprintf(stderr, "%d error(s)\n", errors);
      free(src);
      return EXIT_FAILURE;
    }
    if (!writefile(output, wasm, wasm_size)) {
      fprintf(stderr, "could not write '%s'\n", output);
      free(wasm);
      free(src);
      return EXIT_FAILURE;
    }
    free(wasm);
  } else {
    node_dump(root);
  }

  free(src);
  return EXIT_SUCCESS;
}
