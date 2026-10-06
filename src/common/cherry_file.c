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

#define _POSIX_C_SOURCE 200809L

#include <dirent.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

char* file_read(const char *path, size_t *size) {
  FILE *fp = fopen(path, "rb");
  char *buf;
  long sz;
  if (!fp) { return NULL; }
  fseek(fp, 0, SEEK_END);
  sz = ftell(fp);
  fseek(fp, 0, SEEK_SET);
  buf = sz < 0 ? NULL : malloc((size_t) sz + 1);
  if (buf && fread(buf, 1, (size_t) sz, fp) != (size_t) sz) { free(buf); buf = NULL; }
  if (buf) {
    buf[sz] = '\0';
    *size = (size_t) sz;
  }
  fclose(fp);
  return buf;
}

int file_write(const char *path, const void *data, size_t size) {
  FILE *fp = fopen(path, "wb");
  if (!fp) { return 0; }
  if (fwrite(data, 1, size, fp) != size) { fclose(fp); return 0; }
  fclose(fp);
  return 1;
}

static int file_names_keep_all(const char *name) {
  return name[0] != '.';
}

static int file_cmp(const void *a, const void *b) {
  return strcmp(*(char* const*) a, *(char* const*) b);
}

int file_names(const char *dir, int (*keep)(const char *name), char ***names) {
  DIR *d = opendir(dir);
  struct dirent *e;
  int n = 0, cap = 0;
  *names = NULL;
  if (!d) { return -1; }
  if (!keep) { keep = file_names_keep_all; }
  while ((e = readdir(d))) {
    if (!keep(e->d_name)) { continue; }
    if (n == cap) { cap = cap ? cap * 2 : 16; *names = realloc(*names, sizeof(char*) * (size_t) cap); }
    (*names)[n++] = strdup(e->d_name);
  }
  closedir(d);
  if (n > 1) { qsort(*names, (size_t) n, sizeof(char*), file_cmp); }
  return n;
}

void file_names_free(char **names, int n) {
  int i;
  for (i = 0; i < n; i++) { free(names[i]); }
  free(names);
}

size_t path_dirlen(const char *path) {
  const char *slash = strrchr(path, '/');
  return slash ? (size_t) (slash - path) + 1 : 0;
}
