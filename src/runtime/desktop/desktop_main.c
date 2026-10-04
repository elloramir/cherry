/* Entry point: runs the .wasm file given on the command line. */

#include "desktop.c"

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

int main(int argc, char **argv) {
  uint8_t *wasm;
  uint32_t size;
  int rc;
  if (argc < 2) {
    fprintf(stderr, "usage: %s <file.wasm>\n", argv[0]);
    return EXIT_FAILURE;
  }
  wasm = readfile(argv[1], &size);
  if (!wasm) {
    fprintf(stderr, "could not open '%s'\n", argv[1]);
    return EXIT_FAILURE;
  }
  rc = desktop_start(wasm, size);
  free(wasm);
  return rc;
}
