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

#include <stddef.h>
#include <stdlib.h>
#include <string.h>

typedef struct String String;
struct String {
  size_t size;
  char *c_str;
};

/* Owned strings are always null-terminated; `size` excludes the terminator. */
#define GetStr(s) ((String) { .size = sizeof(s) - 1, .c_str = (char*) (s) })

String   string_new(size_t size);
String   string_from_cstr(const char *cstr);
String   string_from_parts(const char *data, size_t len);
String   string_copy(String s);
String   string_slice(String s, size_t start, size_t end);
String   string_concat(String a, String b);
void     string_free(String *s);
int      string_equal(String a, String b);
int      string_equal_cstr(String s, const char *cstr);
int      string_compare(String a, String b);
int      string_starts_with(String s, const char *prefix);
int      string_ends_with(String s, const char *suffix);
int      string_is_empty(String s);
long     string_find(String s, const char *needle);
unsigned string_hash(String s);
char*    string_to_cstr(String s);

static char* str_alloc(size_t len) {
  char *p = malloc(len + 1);
  if (p) { p[len] = '\0'; }
  return p;
}

String string_new(size_t size) {
  String s;
  s.size = size;
  s.c_str = calloc(size + 1, 1);
  return s;
}

String string_from_cstr(const char *cstr) {
  return string_from_parts(cstr, cstr ? strlen(cstr) : 0);
}

String string_from_parts(const char *data, size_t len) {
  String s;
  s.size = len;
  s.c_str = str_alloc(len);
  if (s.c_str && data) { memcpy(s.c_str, data, len); }
  return s;
}

String string_copy(String s) {
  return string_from_parts(s.c_str, s.size);
}

void string_free(String *s) {
  free(s->c_str);
  s->c_str = NULL;
  s->size = 0;
}

int string_equal(String a, String b) {
  if (a.size != b.size) { return 0; }
  if (a.size == 0) { return 1; }
  if (a.c_str == b.c_str) { return 1; }
  return memcmp(a.c_str, b.c_str, a.size) == 0;
}

int string_equal_cstr(String s, const char *cstr) {
  size_t n = strlen(cstr);
  return s.size == n && memcmp(s.c_str, cstr, n) == 0;
}

int string_compare(String a, String b) {
  size_t n = a.size < b.size ? a.size : b.size;
  int r;
  if (n) {
    r = memcmp(a.c_str, b.c_str, n);
    if (r) { return r; }
  }
  if (a.size < b.size) { return -1; }
  if (a.size > b.size) { return 1; }
  return 0;
}

String string_slice(String s, size_t start, size_t end) {
  if (start > s.size) { start = s.size; }
  if (end > s.size) { end = s.size; }
  if (end < start) { end = start; }
  return string_from_parts(s.c_str + start, end - start);
}

String string_concat(String a, String b) {
  String s;
  s.size = a.size + b.size;
  s.c_str = str_alloc(s.size);
  if (s.c_str) {
    if (a.size) { memcpy(s.c_str, a.c_str, a.size); }
    if (b.size) { memcpy(s.c_str + a.size, b.c_str, b.size); }
  }
  return s;
}

int string_starts_with(String s, const char *prefix) {
  size_t n = strlen(prefix);
  return s.size >= n && memcmp(s.c_str, prefix, n) == 0;
}

int string_ends_with(String s, const char *suffix) {
  size_t n = strlen(suffix);
  return s.size >= n && memcmp(s.c_str + s.size - n, suffix, n) == 0;
}

int string_is_empty(String s) {
  return s.size == 0;
}

long string_find(String s, const char *needle) {
  size_t n = strlen(needle);
  size_t i;
  if (n == 0) { return 0; }
  if (n > s.size) { return -1; }
  for (i = 0; i + n <= s.size; i++) {
    if (memcmp(s.c_str + i, needle, n) == 0) { return (long) i; }
  }
  return -1;
}

unsigned string_hash(String s) {
  unsigned hash = 5381;
  size_t i;
  for (i = 0; i < s.size; i++) {
    hash = ((hash << 5) + hash) ^ (unsigned char) s.c_str[i];
  }
  return hash;
}

char* string_to_cstr(String s) {
  char *p = str_alloc(s.size);
  if (p) { memcpy(p, s.c_str, s.size); }
  return p;
}
