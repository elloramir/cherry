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

/* Single entry point: compiles .as, runs .wasm and builds standalone
** executables. Standalone builds carry the module glued to this binary. */

#define _POSIX_C_SOURCE 199309L

#include "../../cherry_compiler.c"

#include "desktop.c"

#include "../../common/cherry_argparse.c"

#include "desktop_embed.c"

#define CHERRY_PATHMAX 4096

#include "../../cherry_doc.c"

static const Cherry_TargetCallback desktop_callbacks[] = {
  { "onInit" }, { "onFrame" }, { "onEvent" }, { "onClose" }
};

static const Cherry_Target desktop_target = {
  .base_class = "Window",
  .dispatcher_export = "__cherry_dispatch_callback",
  .callbacks = desktop_callbacks,
  .callback_count = sizeof(desktop_callbacks) / sizeof(*desktop_callbacks)
};

static uint8_t* readfile(const char *path, uint32_t *out_size) {
  FILE *fp = fopen(path, "rb");
  uint8_t *buf;
  long size;
  if (!fp) { return NULL; }
  fseek(fp, 0, SEEK_END);
  size = ftell(fp);
  fseek(fp, 0, SEEK_SET);
  buf = malloc((size_t) size);
  if (buf && fread(buf, 1, (size_t) size, fp) != (size_t) size) {
    free(buf);
    buf = NULL;
  }
  fclose(fp);
  *out_size = (uint32_t) size;
  return buf;
}

static int writefile(const char *path, const unsigned char *data, size_t size) {
  FILE *fp = fopen(path, "wb");
  if (!fp) { return 0; }
  fwrite(data, 1, size, fp);
  fclose(fp);
  return 1;
}

static int cmd_build(const char *input, const unsigned char *wasm, size_t size, const char *output) {
  char out[CHERRY_PATHMAX];
  const char *base, *dot;

  if (output) {
    snprintf(out, sizeof out, "%s", output);
  } else {
    base = strrchr(input, '/');
    base = base ? base + 1 : input;
    snprintf(out, sizeof out, "%s", base);
    dot = strrchr(out, '.');
    if (dot && strcmp(dot, ".as") == 0) { ((char*) dot)[0] = '\0'; }
  }

  if (!embed_write(out, wasm, size)) {
    return EXIT_FAILURE;
  }
  printf("built %s\n", out);
  return EXIT_SUCCESS;
}

static int is_wasm(const char *input) {
  const char *dot = strrchr(input, '.');
  return dot && strcmp(dot, ".wasm") == 0;
}

static int run_wasm(const char *path) {
  uint8_t *wasm;
  uint32_t size;
  int rc;
  wasm = readfile(path, &size);
  if (!wasm) { fprintf(stderr, "could not open '%s'\n", path); return EXIT_FAILURE; }
  rc = desktop_start(wasm, size);
  free(wasm);
  return rc;
}

int main(int argc, char **argv) {
  ArgParse ap;
  const char *cmd;
  const char *input;
  const char *output;
  unsigned char *wasm;
  uint32_t size;
  size_t wasm_size = 0;
  int errors = 0;

  /* A standalone executable runs the module glued to itself. */
  wasm = embed_read_self(&size);
  if (wasm) {
    int rc = desktop_start(wasm, size);
    free(wasm);
    return rc;
  }

  arg_init(&ap, argv[0]);
  ap.description = "cherry: an ActionScript 3 to WebAssembly compiler";
  ap.usage =
    "cherry <file.as> [-o out.wasm]     compile to wasm\n"
    "       cherry <file.wasm>                 run a wasm module\n"
    "       cherry run <file.as>               compile and run\n"
    "       cherry build <file.as> [-o game]   build a standalone executable\n"
    "       cherry doc <dir|file.as>... [-o docs/api]   generate Markdown API docs";
  arg_command(&ap, "run", "compile and run in the desktop runtime");
  arg_command(&ap, "build", "build a standalone executable");
  arg_command(&ap, "doc", "generate the API reference (Markdown) from doc comments");
  arg_option(&ap, "--output", 'o', 1, "output file (wasm, or executable for build)");
  if (!arg_parse(&ap, argc, argv)) {
    return EXIT_FAILURE;
  }

  cmd = ap.command;
  input = ap.npositionals ? ap.positionals[0] : NULL;
  output = arg_value(&ap, "--output");

  if (cmd && strcmp(cmd, "doc") == 0) {
    if (!ap.npositionals) { arg_usage(&ap); return EXIT_FAILURE; }
    return cherry_doc(ap.positionals, ap.npositionals, output ? output : "docs/api") ? EXIT_SUCCESS : EXIT_FAILURE;
  }

  if (!input) {
    arg_usage(&ap);
    return EXIT_FAILURE;
  }

  if (!cmd && is_wasm(input)) {
    return run_wasm(input);
  }

  if (!cmd && !output) {
    return cherry_dump(input) ? EXIT_SUCCESS : EXIT_FAILURE;
  }

  wasm = cherry_compile(input, &wasm_size, &errors, &desktop_target);
  if (!wasm || errors) {
    if (!wasm) { fprintf(stderr, "%d error(s)\n", errors ? errors : 1); }
    return EXIT_FAILURE;
  }

  if (cmd && strcmp(cmd, "run") == 0) {
    int rc = desktop_start(wasm, (uint32_t) wasm_size);
    free(wasm);
    return rc;
  }
  if (cmd && strcmp(cmd, "build") == 0) {
    int rc = cmd_build(input, wasm, wasm_size, output);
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
