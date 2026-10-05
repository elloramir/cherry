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

/* Source formatter: indentation, whitespace and blank lines. It works on lines and keeps the
** line breaks, the spacing inside a line and every comment as written. */

#include <stdlib.h>
#include <string.h>

typedef struct Fmt {
  char *out;
  size_t len;
  size_t cap;
  int top;
  char type[256];
  int base[256];
  int orig[256];
  int sw[256];
  int in_comment;
  int comment_col;
  int pending_switch;
  int line_indent;
  int line_orig;
  int stmt_indent;
  int stmt_orig;
  int op_cont;
} Fmt;

static void fmt_put(Fmt *f, const char *s, size_t n) {
  if (f->len + n + 1 > f->cap) {
    f->cap = (f->len + n + 1) * 2;
    f->out = realloc(f->out, f->cap);
  }
  memcpy(f->out + f->len, s, n);
  f->len += n;
}

static void fmt_spaces(Fmt *f, int n) {
  while (n-- > 0) { fmt_put(f, " ", 1); }
}

static int fmt_ident(char c) {
  return (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '_' || c == '$';
}

static int fmt_word(const char *s, const char *w) {
  size_t n = strlen(w);
  return strncmp(s, w, n) == 0 && !fmt_ident(s[n]);
}

static int fmt_open(const Fmt *f, int top) {
  return top > 0 && f->type[top - 1] != '{';
}

static int fmt_indent(const Fmt *f, const char *line, int orig) {
  int t = f->top - 1;
  int n;
  if (t >= 0 && (line[0] == '}' || line[0] == ')' || line[0] == ']')) { return f->base[t]; }
  if (fmt_open(f, f->top)) {
    n = orig + f->base[t] - f->orig[t];
  } else if (f->op_cont) {
    n = f->stmt_indent + 2;
  } else if (t < 0) {
    return 0;
  } else {
    n = f->base[t] + 2;
    if (f->sw[t] == 2 && !fmt_word(line, "case") && !fmt_word(line, "default")) { n += 2; }
    return n;
  }
  return n < 0 ? 0 : n;
}

static void fmt_scan(Fmt *f, const char *s, size_t n) {
  size_t i = 0;
  char prev = 0;
  char prev2 = 0;
  while (i < n) {
    char c = s[i];
    if (f->in_comment) {
      if (c == '*' && i + 1 < n && s[i + 1] == '/') { f->in_comment = 0; i += 2; prev = ')'; continue; }
      i++;
      continue;
    }
    if (c == '/' && i + 1 < n && s[i + 1] == '/') { goto done; }
    if (c == '/' && i + 1 < n && s[i + 1] == '*') { f->in_comment = 1; i += 2; continue; }
    if (c == '"' || c == '\'') {
      size_t j = i + 1;
      while (j < n && s[j] != c) { if (s[j] == '\\') { j++; } j++; }
      i = j + 1;
      prev = 'a';
      continue;
    }
    if (c == '/' && prev != 'a' && prev != ')') {
      size_t j = i + 1;
      while (j < n && s[j] != '/') { if (s[j] == '\\') { j++; } j++; }
      i = j + 1;
      while (i < n && fmt_ident(s[i])) { i++; }
      prev = 'a';
      continue;
    }
    if (fmt_ident(c)) {
      size_t j = i;
      while (j < n && fmt_ident(s[j])) { j++; }
      if (j - i == 6 && strncmp(s + i, "switch", 6) == 0) { f->pending_switch = 1; }
      i = j;
      prev = 'a';
      continue;
    }
    if (c == '{' || c == '(' || c == '[') {
      if (f->top < 255) {
        f->type[f->top] = c;
        f->base[f->top] = c == '{' && !fmt_open(f, f->top) ? f->stmt_indent : f->line_indent;
        f->orig[f->top] = f->line_orig;
        f->sw[f->top] = c == '{' && f->pending_switch ? 1 : 0;
        f->top++;
      }
      if (c == '{') { f->pending_switch = 0; }
    } else if (c == '}' || c == ')' || c == ']') {
      if (f->top > 0) { f->top--; }
    }
    if (c != ' ' && c != '\t') { prev2 = prev; prev = (c == ')' || c == ']') ? ')' : c; }
    i++;
  }
done:
  f->op_cont = prev != 0 && strchr("+-*/%&|^=<>?.", prev) && !(prev == prev2 && (prev == '+' || prev == '-')) && !f->in_comment;
}

static void fmt_line(Fmt *f, const char *s, size_t n, int *blank) {
  size_t b = 0;
  size_t e = n;
  int indent;
  while (e > 0 && (s[e - 1] == ' ' || s[e - 1] == '\t' || s[e - 1] == '\r')) { e--; }
  if (f->in_comment) {
    if (f->comment_col == 0) {
      fmt_put(f, s, e);
    } else {
      while (b < e && (s[b] == ' ' || s[b] == '\t')) { b++; }
      if (b < e && s[b] == '*' && (b + 1 >= e || s[b + 1] != '*')) {
        fmt_spaces(f, f->comment_col + 1);
        fmt_put(f, s + b, e - b);
      } else {
        fmt_put(f, s, e);
      }
    }
    fmt_put(f, "\n", 1);
    fmt_scan(f, s, e);
    *blank = 0;
    return;
  }
  while (b < e && (s[b] == ' ' || s[b] == '\t')) { b++; }
  if (b == e) {
    if (!*blank && f->len > 0) { fmt_put(f, "\n", 1); }
    *blank = 1;
    return;
  }
  indent = fmt_indent(f, s + b, (int) b);
  f->comment_col = indent;
  f->line_indent = indent;
  f->line_orig = (int) b;
  if (!fmt_open(f, f->top) && !f->op_cont) {
    f->stmt_indent = indent;
    f->stmt_orig = (int) b;
  }
  fmt_spaces(f, indent);
  fmt_put(f, s + b, e - b);
  fmt_put(f, "\n", 1);
  if ((fmt_word(s + b, "case") || fmt_word(s + b, "default")) && f->top > 0 && f->type[f->top - 1] == '{' && f->sw[f->top - 1]) {
    f->sw[f->top - 1] = 2;
  }
  fmt_scan(f, s + b, e - b);
  *blank = 0;
}

static char* fmt_text(const char *src) {
  Fmt f;
  const char *p = src;
  int blank = 1;
  memset(&f, 0, sizeof f);
  while (*p) {
    const char *nl = strchr(p, '\n');
    size_t n = nl ? (size_t) (nl - p) : strlen(p);
    fmt_line(&f, p, n, &blank);
    p += n + (nl ? 1 : 0);
  }
  while (f.len > 1 && f.out[f.len - 1] == '\n' && f.out[f.len - 2] == '\n') { f.len--; }
  if (f.len == 0) { fmt_put(&f, "", 0); }
  f.out[f.len] = '\0';
  return f.out;
}
