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

/* Self-embedding for the desktop runtime. A standalone executable is a copy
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

#if defined(_WIN32)
  #include <windows.h>
#elif defined(__APPLE__)
  #include <mach-o/dyld.h>
#else
  #include <unistd.h>
#endif
#if !defined(_WIN32)
  #include <sys/stat.h>
#endif

#define EMBED_MAGIC   "CHRY"
#define EMBED_TRAILER 8
#define EMBED_PATHMAX 4096

static int embed_self_path(char *buf, size_t n) {
#if defined(_WIN32)
  DWORD k = GetModuleFileNameA(NULL, buf, (DWORD) n);
  return k > 0 && (size_t) k < n;
#elif defined(__APPLE__)
  uint32_t k = (uint32_t) n;
  return _NSGetExecutablePath(buf, &k) == 0;
#else
  ssize_t k = readlink("/proc/self/exe", buf, n - 1);
  if (k <= 0) { return 0; }
  buf[k] = '\0';
  return 1;
#endif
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

static void embed_set_exec(const char *path) {
#if defined(_WIN32)
  (void) path;
#else
  chmod(path, 0755);
#endif
}

static int embed_write(const char *out, const unsigned char *wasm, size_t size) {
  char self[EMBED_PATHMAX];
  unsigned char buf[65536];
  FILE *fp, *runner;
  size_t n;
  uint32_t len = (uint32_t) size;

  if (!embed_self_path(self, sizeof self)) {
    fprintf(stderr, "could not locate the running binary\n");
    return 0;
  }
  runner = fopen(self, "rb");
  if (!runner) {
    fprintf(stderr, "could not open runtime '%s'\n", self);
    return 0;
  }
  fp = fopen(out, "wb");
  if (!fp) {
    fprintf(stderr, "could not write '%s'\n", out);
    fclose(runner);
    return 0;
  }

  while ((n = fread(buf, 1, sizeof buf, runner)) > 0) {
    if (fwrite(buf, 1, n, fp) != n) { fclose(runner); fclose(fp); return 0; }
  }
  fclose(runner);

  if (fwrite(wasm, 1, size, fp) != size || fwrite(&len, sizeof len, 1, fp) != 1) {
    fclose(fp);
    return 0;
  }
  fwrite(EMBED_MAGIC, 1, 4, fp);
  fclose(fp);

  embed_set_exec(out);
  return 1;
}
