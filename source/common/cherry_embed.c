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

/* Self-embedding. A standalone executable is a copy
** of this binary with the compiled module glued to its tail:
**
**   [binary][wasm bytes][size:u32]["CHRY"]
**
** The reader walks back from the end of the file to find the module.
*/

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define EMBED_MAGIC   "CHRY"
#define EMBED_TRAILER 8
#define EMBED_PATHMAX 4096

static int embed_self_path(char *buf, size_t n) {
  return platform_exe_path(buf, n);
}

static uint8_t* embed_read(const char *path, uint32_t *out_size) {
  FILE *fp = fopen(path, "rb");
  long size;
  uint32_t len;
  uint8_t magic[4];
  uint8_t *buf;

  if (!fp) { return NULL; }
  fseek(fp, 0, SEEK_END);
  size = ftell(fp);
  if (size < EMBED_TRAILER) { fclose(fp); return NULL; }

  fseek(fp, size - EMBED_TRAILER, SEEK_SET);
  if (fread(&len, sizeof len, 1, fp) != 1 || fread(magic, sizeof magic, 1, fp) != 1) {
    fclose(fp);
    return NULL;
  }
  if (memcmp(magic, EMBED_MAGIC, 4) != 0 || len == 0 || (long) len > size - EMBED_TRAILER) {
    fclose(fp);
    return NULL;
  }

  buf = malloc(len);
  if (!buf) { fclose(fp); return NULL; }
  fseek(fp, size - EMBED_TRAILER - (long) len, SEEK_SET);
  if (fread(buf, 1, len, fp) != len) { free(buf); fclose(fp); return NULL; }
  fclose(fp);
  *out_size = len;
  return buf;
}

static uint8_t* embed_read_self(uint32_t *out_size) {
  char path[EMBED_PATHMAX];
  if (!embed_self_path(path, sizeof path)) { return NULL; }
  return embed_read(path, out_size);
}

/* An executable made for macOS is an application bundle, Name.app, whose binary is the runtime as it was built (it is signed, and
** gluing bytes to it would break the signature that Apple Silicon checks): the module is a file of the bundle, Resources/main.wasm,
** and the program runs in Resources, where its data files go too. */
#define EMBED_BUNDLE_WASM "Contents/Resources/main.wasm"

/* The folder of the bundle when the running executable is Name.app/Contents/MacOS/x, or 0. */
static int embed_bundle_dir(char *buf, size_t n) {
  char *p;
  if (!platform_exe_path(buf, n)) { return 0; }
  p = strstr(buf, ".app/Contents/MacOS/");
  if (!p) { return 0; }
  p[4] = '\0';
  return 1;
}

/* The module of a bundle and, as the program's folder, its Resources; NULL when this is not a bundle that has one. */
static uint8_t* embed_read_bundle(uint32_t *out_size, char *resources, size_t n) {
  char path[EMBED_PATHMAX];
  if (!embed_bundle_dir(resources, n)) { return NULL; }
  snprintf(path, sizeof path, "%s/" EMBED_BUNDLE_WASM, resources);
  snprintf(resources + strlen(resources), n - strlen(resources), "/Contents/Resources");
  {
    FILE *fp = fopen(path, "rb");
    long size;
    uint8_t *buf;
    if (!fp) { return NULL; }
    fseek(fp, 0, SEEK_END);
    size = ftell(fp);
    fseek(fp, 0, SEEK_SET);
    if (size <= 0) { fclose(fp); return NULL; }
    buf = malloc((size_t) size);
    if (!buf || fread(buf, 1, (size_t) size, fp) != (size_t) size) { free(buf); fclose(fp); return NULL; }
    fclose(fp);
    *out_size = (uint32_t) size;
    return buf;
  }
}

static void embed_set_exec(const char *path) {
#if defined(_WIN32)
  (void) path;
#else
  chmod(path, 0755);
#endif
}

static int embed_copy(FILE *to, const char *from) {
  unsigned char buf[65536];
  size_t n;
  FILE *fp = fopen(from, "rb");
  if (!fp) { return 0; }
  while ((n = fread(buf, 1, sizeof buf, fp)) > 0) {
    if (fwrite(buf, 1, n, to) != n) { fclose(fp); return 0; }
  }
  fclose(fp);
  return 1;
}

/* A Windows executable starts a console unless its header says it is a window program: the subsystem of the PE optional header
** (2 = GUI, 3 = console). The runtime is built as a console program, which the compiler needs; a game made from it is set to GUI. */
static int embed_set_gui(FILE *fp) {
  unsigned char b[4];
  uint32_t pe;
  if (fseek(fp, 0x3c, SEEK_SET) != 0 || fread(b, 1, 4, fp) != 4) { return 0; }
  pe = (uint32_t) b[0] | (uint32_t) b[1] << 8 | (uint32_t) b[2] << 16 | (uint32_t) b[3] << 24;
  if (fseek(fp, (long) pe, SEEK_SET) != 0 || fread(b, 1, 4, fp) != 4 || memcmp(b, "PE\0\0", 4) != 0) { return 0; }
  /* signature (4) + file header (20) + subsystem at 68 in the optional header */
  if (fseek(fp, (long) pe + 4 + 20 + 68, SEEK_SET) != 0) { return 0; }
  b[0] = 2; b[1] = 0;
  return fwrite(b, 1, 2, fp) == 2;
}

/* Name.app/Contents/{Info.plist, MacOS/Name, Resources/main.wasm} */
static int embed_write_bundle(const char *out, const char *runtime, const unsigned char *wasm, size_t size) {
  char app[EMBED_PATHMAX], name[256], path[EMBED_PATHMAX];
  const char *base;
  size_t k;
  FILE *fp;
  snprintf(app, sizeof app, "%s", out);
  k = strlen(app);
  while (k > 1 && app[k - 1] == '/') { app[--k] = '\0'; }
  if (k < 4 || strcmp(app + k - 4, ".app") != 0) { snprintf(app + k, sizeof app - k, ".app"); }
  base = strrchr(app, '/');
  base = base ? base + 1 : app;
  snprintf(name, sizeof name, "%.*s", (int) (strlen(base) - 4), base);
  mkdir(app, 0755);
  snprintf(path, sizeof path, "%s/Contents", app); mkdir(path, 0755);
  snprintf(path, sizeof path, "%s/Contents/MacOS", app); mkdir(path, 0755);
  snprintf(path, sizeof path, "%s/Contents/Resources", app); mkdir(path, 0755);

  snprintf(path, sizeof path, "%s/Contents/MacOS/%s", app, name);
  fp = fopen(path, "wb");
  if (!fp || !embed_copy(fp, runtime)) { if (fp) { fclose(fp); } fprintf(stderr, "could not write '%s'\n", path); return 0; }
  fclose(fp);
  embed_set_exec(path);

  snprintf(path, sizeof path, "%s/" EMBED_BUNDLE_WASM, app);
  fp = fopen(path, "wb");
  if (!fp || fwrite(wasm, 1, size, fp) != size) { if (fp) { fclose(fp); } fprintf(stderr, "could not write '%s'\n", path); return 0; }
  fclose(fp);

  snprintf(path, sizeof path, "%s/Contents/Info.plist", app);
  fp = fopen(path, "wb");
  if (!fp) { fprintf(stderr, "could not write '%s'\n", path); return 0; }
  fprintf(fp,
    "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"
    "<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">\n"
    "<plist version=\"1.0\">\n<dict>\n"
    "  <key>CFBundleExecutable</key><string>%s</string>\n"
    "  <key>CFBundleName</key><string>%s</string>\n"
    "  <key>CFBundleIdentifier</key><string>cherry.%s</string>\n"
    "  <key>CFBundlePackageType</key><string>APPL</string>\n"
    "  <key>CFBundleShortVersionString</key><string>1.0</string>\n"
    "  <key>CFBundleVersion</key><string>1</string>\n"
    "  <key>LSMinimumSystemVersion</key><string>10.13</string>\n"
    "  <key>NSHighResolutionCapable</key><true/>\n"
    "</dict>\n</plist>\n", name, name, name);
  fclose(fp);
  return 1;
}

/* Writes the executable `out` for `platform` ("linux", "windows" or "macos") from the runtime binary `runtime` (NULL: this one). */
static int embed_write(const char *out, const unsigned char *wasm, size_t size, const char *runtime, const char *platform) {
  char self[EMBED_PATHMAX];
  FILE *fp;
  uint32_t len = (uint32_t) size;

  if (!runtime) {
    if (!embed_self_path(self, sizeof self)) {
      fprintf(stderr, "could not locate the running binary\n");
      return 0;
    }
    runtime = self;
  }
  if (strcmp(platform, "macos") == 0) { return embed_write_bundle(out, runtime, wasm, size); }

  fp = fopen(out, "w+b");
  if (!fp) {
    fprintf(stderr, "could not write '%s'\n", out);
    return 0;
  }
  if (!embed_copy(fp, runtime)) {
    fprintf(stderr, "could not read the runtime '%s'\n", runtime);
    fclose(fp);
    return 0;
  }
  if (fwrite(wasm, 1, size, fp) != size || fwrite(&len, sizeof len, 1, fp) != 1 || fwrite(EMBED_MAGIC, 1, 4, fp) != 4) {
    fclose(fp);
    return 0;
  }
  if (strcmp(platform, "windows") == 0 && !embed_set_gui(fp)) {
    fprintf(stderr, "the runtime '%s' is not a Windows executable\n", runtime);
    fclose(fp);
    return 0;
  }
  fclose(fp);

  embed_set_exec(out);
  return 1;
}
