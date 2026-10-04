/* Single entry point: compiles .as, runs .wasm and builds standalone
** executables. Standalone builds carry the module glued to this binary. */

#define _POSIX_C_SOURCE 199309L

#include "../../cherry_compiler.c"

#include "desktop.c"

#include "../../common/cherry_argparse.c"

#include <unistd.h>
#include <sys/stat.h>

/* Standalone executables produced by `cherry build` carry the module in a
** footer: [wasm bytes][size:u32][magic:4]. */
#define EMBED_MAGIC "CHRY"
#define CHERRY_PATHMAX 4096

static int self_path(char *buf, size_t n) {
  ssize_t k = readlink("/proc/self/exe", buf, n - 1);
  if (k <= 0) { return 0; }
  buf[k] = '\0';
  return 1;
}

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

static uint8_t* read_embedded(uint32_t *out_size) {
  char path[CHERRY_PATHMAX];
  FILE *fp;
  long size;
  uint32_t len;
  uint8_t magic[4];
  uint8_t *buf;

  if (!self_path(path, sizeof path)) { return NULL; }
  fp = fopen(path, "rb");
  if (!fp) { return NULL; }
  fseek(fp, 0, SEEK_END);
  size = ftell(fp);
  if (size < 8) { fclose(fp); return NULL; }

  fseek(fp, size - 8, SEEK_SET);
  if (fread(&len, sizeof len, 1, fp) != 1) { fclose(fp); return NULL; }
  if (fread(magic, sizeof magic, 1, fp) != 1) { fclose(fp); return NULL; }
  if (memcmp(magic, EMBED_MAGIC, 4) != 0 || len == 0 || (long) len > size - 8) {
    fclose(fp);
    return NULL;
  }

  buf = malloc(len);
  if (!buf) { fclose(fp); return NULL; }
  fseek(fp, size - 8 - (long) len, SEEK_SET);
  if (fread(buf, 1, len, fp) != len) { free(buf); fclose(fp); return NULL; }
  fclose(fp);
  *out_size = len;
  return buf;
}

/* Glue the compiled wasm onto a copy of this binary, then tag the tail with
** [size:u32]["CHRY"] so the runtime loads the embedded module. */
static int cmd_build(const char *input, const unsigned char *wasm, size_t size, const char *output) {
  char out[CHERRY_PATHMAX], self[CHERRY_PATHMAX];
  const char *base, *dot;
  FILE *fp, *runner;
  unsigned char buf[65536];
  size_t n;
  uint32_t len = (uint32_t) size;

  if (output) {
    snprintf(out, sizeof out, "%s", output);
  } else {
    base = strrchr(input, '/');
    base = base ? base + 1 : input;
    snprintf(out, sizeof out, "%s", base);
    dot = strrchr(out, '.');
    if (dot && strcmp(dot, ".as") == 0) { ((char*) dot)[0] = '\0'; }
  }

  if (!self_path(self, sizeof self)) {
    fprintf(stderr, "could not locate the running binary\n");
    return EXIT_FAILURE;
  }
  runner = fopen(self, "rb");
  if (!runner) {
    fprintf(stderr, "could not open runtime '%s'\n", self);
    return EXIT_FAILURE;
  }
  fp = fopen(out, "wb");
  if (!fp) {
    fprintf(stderr, "could not write '%s'\n", out);
    fclose(runner);
    return EXIT_FAILURE;
  }

  while ((n = fread(buf, 1, sizeof buf, runner)) > 0) {
    if (fwrite(buf, 1, n, fp) != n) { fclose(runner); fclose(fp); return EXIT_FAILURE; }
  }
  fclose(runner);

  fwrite(wasm, 1, size, fp);
  fwrite(&len, sizeof len, 1, fp);
  fwrite(EMBED_MAGIC, 1, 4, fp);
  fclose(fp);

  chmod(out, 0755);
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
  wasm = read_embedded(&size);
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

  if (!cmd && is_wasm(input)) {
    return run_wasm(input);
  }

  if (!cmd && !output) {
    return cherry_dump(input) ? EXIT_SUCCESS : EXIT_FAILURE;
  }

  wasm = cherry_compile(input, &wasm_size, &errors);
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
