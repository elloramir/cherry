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

/* Markdown API reference generator. It parses ActionScript sources with the
** regular parser and renders the AST: every comment written right above a
** class, interface, function or variable becomes its documentation. */

#include <dirent.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

#ifndef CHERRY_PATHMAX
#define CHERRY_PATHMAX 4096
#endif

typedef struct DocBuf {
  char *data;
  size_t size;
  size_t cap;
} DocBuf;

typedef struct DocEntry {
  String pkg;
  Node *decl;
} DocEntry;

typedef struct DocSet {
  DocEntry *items;
  int count;
  int cap;
} DocSet;

static void buf_put(DocBuf *b, const char *s, size_t n) {
  if (b->size + n + 1 > b->cap) {
    size_t cap = b->cap ? b->cap : 256;
    while (cap < b->size + n + 1) { cap *= 2; }
    b->data = realloc(b->data, cap);
    b->cap = cap;
  }
  memcpy(b->data + b->size, s, n);
  b->size += n;
  b->data[b->size] = '\0';
}

static void buf_str(DocBuf *b, const char *s) {
  buf_put(b, s, strlen(s));
}

static void buf_string(DocBuf *b, String s) {
  if (s.size) { buf_put(b, s.c_str, s.size); }
}

static void buf_printf(DocBuf *b, const char *fmt, ...) {
  char tmp[512];
  va_list ap;
  va_start(ap, fmt);
  vsnprintf(tmp, sizeof tmp, fmt, ap);
  va_end(ap);
  buf_str(b, tmp);
}

static void buf_free(DocBuf *b) {
  free(b->data);
  b->data = NULL;
  b->size = b->cap = 0;
}

/* Strips comment markers (//, ///, slash-star, star-slash and leading stars)
** from a raw comment span and returns the remaining text, one line each. */
static char* doc_text(const char *raw, int length) {
  DocBuf out = {0};
  const char *p = raw;
  const char *end = raw + length;

  while (p < end) {
    const char *eol = memchr(p, '\n', (size_t) (end - p));
    const char *line_end = eol ? eol : end;
    const char *a = p;
    const char *b = line_end;

    while (a < b && (*a == ' ' || *a == '\t' || *a == '\r')) { a++; }
    while (b > a && (b[-1] == ' ' || b[-1] == '\t' || b[-1] == '\r')) { b--; }

    if (b - a >= 2 && a[0] == '/' && a[1] == '/') {
      a += 2;
      while (a < b && *a == '/') { a++; }
    } else {
      if (b - a >= 2 && a[0] == '/' && a[1] == '*') {
        a += 2;
        while (a < b && *a == '*') { a++; }
      }
      if (b - a >= 2 && b[-2] == '*' && b[-1] == '/') {
        b -= 2;
        while (b > a && b[-1] == '*') { b--; }
      }
      if (a < b && *a == '*') { a++; }
    }
    if (a < b && *a == ' ') { a++; }
    while (b > a && (b[-1] == ' ' || b[-1] == '\t')) { b--; }

    buf_put(&out, a, (size_t) (b - a));
    buf_put(&out, "\n", 1);
    p = eol ? eol + 1 : end;
  }

  if (!out.data) { buf_str(&out, ""); }
  /* Trim blank lines at both ends. */
  {
    char *s = out.data;
    size_t n = out.size;
    while (n && (s[n - 1] == '\n' || s[n - 1] == ' ')) { s[--n] = '\0'; }
    while (*s == '\n') { s++; n--; }
    memmove(out.data, s, n + 1);
  }
  return out.data;
}

static int starts_with_tag(const char *line, const char *tag) {
  size_t n = strlen(tag);
  return strncmp(line, tag, n) == 0 && (line[n] == ' ' || line[n] == '\0');
}

/* Renders doc text as markdown: free text first, then @param / @return /
** @throws tags turned into lists. */
static void doc_render(DocBuf *out, const Node *n, int heading_level) {
  char *text;
  char *line;
  char *next;
  DocBuf params = {0}, ret = {0}, throws = {0}, body = {0};
  DocBuf *cur = &body;

  (void) heading_level;
  if (!n->doc || n->doc_length == 0) { return; }
  text = doc_text(n->doc, n->doc_length);

  for (line = text; line; line = next) {
    char *nl = strchr(line, '\n');
    next = nl ? nl + 1 : NULL;
    if (nl) { *nl = '\0'; }

    if (starts_with_tag(line, "@param")) {
      char *rest = line + 6;
      char *name;
      while (*rest == ' ') { rest++; }
      name = rest;
      while (*rest && *rest != ' ') { rest++; }
      buf_str(&params, "- `");
      buf_put(&params, name, (size_t) (rest - name));
      buf_str(&params, "`");
      while (*rest == ' ') { rest++; }
      if (*rest) { buf_str(&params, " - "); buf_str(&params, rest); }
      cur = &params;
    } else if (starts_with_tag(line, "@return") || starts_with_tag(line, "@returns")) {
      char *rest = line + (line[7] == 's' ? 8 : 7);
      while (*rest == ' ') { rest++; }
      buf_str(&ret, rest);
      cur = &ret;
    } else if (starts_with_tag(line, "@throws")) {
      char *rest = line + 7;
      while (*rest == ' ') { rest++; }
      buf_str(&throws, "- ");
      buf_str(&throws, rest);
      cur = &throws;
    } else {
      /* Continuation lines stay with the tag they follow. */
      if (cur != &body && *line == '\0') { cur = &body; }
      else if (cur != &body) { buf_str(cur, " "); buf_str(cur, line); continue; }
      buf_str(&body, line);
      buf_str(&body, "\n");
      continue;
    }
    buf_str(cur, "\n");
  }

  if (body.size) { buf_str(out, body.data); buf_str(out, "\n"); }
  if (params.size) { buf_str(out, "**Parameters**\n\n"); buf_str(out, params.data); buf_str(out, "\n"); }
  if (ret.size) { buf_str(out, "**Returns** "); buf_str(out, ret.data); buf_str(out, "\n\n"); }
  if (throws.size) { buf_str(out, "**Throws**\n\n"); buf_str(out, throws.data); buf_str(out, "\n"); }

  free(text);
  buf_free(&params); buf_free(&ret); buf_free(&throws); buf_free(&body);
}

/* First sentence of a doc comment, on one line, safe for a table cell. */
static void doc_summary(DocBuf *out, const Node *n) {
  char *text;
  char *p;
  char *dot;
  if (!n->doc || n->doc_length == 0) { return; }
  text = doc_text(n->doc, n->doc_length);
  for (p = text; *p; p++) {
    if (*p == '\n') {
      if (p[1] == '\n' || p[1] == '@') { *p = '\0'; break; }
      *p = ' ';
    }
  }
  dot = strstr(text, ". ");
  if (dot) { dot[1] = '\0'; }
  for (p = text; *p; p++) {
    if (*p == '|') { buf_str(out, "\\|"); }
    else if (*p == '@' && p == text) { break; }
    else { buf_put(out, p, 1); }
  }
  free(text);
}

static void put_modifiers(DocBuf *b, int flags) {
  if (flags & MOD_PUBLIC)    { buf_str(b, "public "); }
  if (flags & MOD_PROTECTED) { buf_str(b, "protected "); }
  if (flags & MOD_INTERNAL)  { buf_str(b, "internal "); }
  if (flags & MOD_PRIVATE)   { buf_str(b, "private "); }
  if (flags & MOD_STATIC)    { buf_str(b, "static "); }
  if (flags & MOD_FINAL)     { buf_str(b, "final "); }
  if (flags & MOD_OVERRIDE)  { buf_str(b, "override "); }
  if (flags & MOD_DYNAMIC)   { buf_str(b, "dynamic "); }
  if (flags & MOD_NATIVE)    { buf_str(b, "native "); }
}

static void put_literal(DocBuf *b, Node *n) {
  if (!n) { return; }
  switch (n->type) {
    case NODE_NUMBER: buf_printf(b, "%.15g", n->as.number.value); break;
    case NODE_STRING:
      buf_str(b, "\"");
      buf_string(b, n->as.string.value);
      buf_str(b, "\"");
      break;
    case NODE_BOOL: buf_str(b, n->as.bool_.value ? "true" : "false"); break;
    case NODE_NULL: buf_str(b, "null"); break;
    case NODE_UNARY:
      if (n->as.unary.op == TOK_SUB && n->as.unary.operand->type == NODE_NUMBER) {
        buf_printf(b, "-%.15g", n->as.unary.operand->as.number.value);
        break;
      }
      buf_str(b, "...");
      break;
    case NODE_IDENT: buf_string(b, n->as.ident.name); break;
    case NODE_MEMBER:
      put_literal(b, n->as.member.obj);
      buf_str(b, ".");
      buf_string(b, n->as.member.name);
      break;
    default: buf_str(b, "..."); break;
  }
}

static void put_typed_name(DocBuf *b, String name, String type, Node *init) {
  buf_string(b, name);
  if (type.size) { buf_str(b, ":"); buf_string(b, type); }
  if (init) { buf_str(b, " = "); put_literal(b, init); }
}

static void put_params(DocBuf *b, NodeList *params) {
  int i;
  buf_str(b, "(");
  for (i = 0; i < params->count; i++) {
    Node *p = params->items[i];
    if (i) { buf_str(b, ", "); }
    if (p->as.param.rest) { buf_str(b, "..."); }
    put_typed_name(b, p->as.param.name, p->as.param.type, p->as.param.value);
  }
  buf_str(b, ")");
}

static void put_function_sig(DocBuf *b, Node *fn) {
  put_modifiers(b, fn->as.function.flags);
  buf_str(b, "function ");
  if (fn->as.function.flags & MOD_GET) { buf_str(b, "get "); }
  if (fn->as.function.flags & MOD_SET) { buf_str(b, "set "); }
  buf_string(b, fn->as.function.name);
  put_params(b, &fn->as.function.params);
  if (fn->as.function.rettype.size) {
    buf_str(b, ":");
    buf_string(b, fn->as.function.rettype);
  }
}

static void put_class_sig(DocBuf *b, Node *c) {
  int i;
  if (c->type == NODE_INTERFACE) {
    put_modifiers(b, c->as.interface_.flags);
    buf_str(b, "interface ");
    buf_string(b, c->as.interface_.name);
    for (i = 0; i < c->as.interface_.extends.count; i++) {
      buf_str(b, i ? ", " : " extends ");
      buf_string(b, c->as.interface_.extends.items[i]->as.ident.name);
    }
    return;
  }
  put_modifiers(b, c->as.class_.flags);
  buf_str(b, "class ");
  buf_string(b, c->as.class_.name);
  for (i = 0; i < c->as.class_.tparams.count; i++) {
    buf_str(b, i ? ", " : "<");
    buf_string(b, c->as.class_.tparams.items[i]->as.ident.name);
    if (i == c->as.class_.tparams.count - 1) { buf_str(b, ">"); }
  }
  if (c->as.class_.superclass) {
    buf_str(b, " extends ");
    buf_string(b, c->as.class_.superclass->as.ident.name);
  }
  for (i = 0; i < c->as.class_.interfaces.count; i++) {
    buf_str(b, i ? ", " : " implements ");
    buf_string(b, c->as.class_.interfaces.items[i]->as.ident.name);
  }
}

static int doc_visible(int flags) {
  return (flags & (MOD_PUBLIC | MOD_PROTECTED)) != 0;
}

static int doc_hidden_name(String name) {
  return name.size >= 2 && name.c_str[0] == '_' && name.c_str[1] == '_';
}

static NodeList* class_members(Node *c) {
  Node *body = c->type == NODE_INTERFACE ? c->as.interface_.body : c->as.class_.body;
  return body ? &body->as.block.stmts : NULL;
}

static String class_name(Node *c) {
  return c->type == NODE_INTERFACE ? c->as.interface_.name : c->as.class_.name;
}

static String entry_name(Node *d) {
  switch (d->type) {
    case NODE_CLASS:     return d->as.class_.name;
    case NODE_INTERFACE: return d->as.interface_.name;
    case NODE_FUNCTION:  return d->as.function.name;
    default:             return d->as.var.decls.count ? d->as.var.decls.items[0]->as.vardecl.name : GetStr("");
  }
}

static int entry_flags(Node *d) {
  switch (d->type) {
    case NODE_CLASS:     return d->as.class_.flags;
    case NODE_INTERFACE: return d->as.interface_.flags;
    case NODE_FUNCTION:  return d->as.function.flags;
    default:             return d->as.var.flags;
  }
}

static const char* entry_kind(Node *d) {
  switch (d->type) {
    case NODE_CLASS:     return "class";
    case NODE_INTERFACE: return "interface";
    case NODE_FUNCTION:  return "function";
    default:             return (d->as.var.flags & MOD_CONST) ? "constant" : "variable";
  }
}

static int kind_rank(Node *d) {
  switch (d->type) {
    case NODE_CLASS:     return 0;
    case NODE_INTERFACE: return 1;
    case NODE_FUNCTION:  return 2;
    default:             return 3;
  }
}

static int entry_cmp(const void *pa, const void *pb) {
  const DocEntry *a = pa;
  const DocEntry *b = pb;
  int c = string_compare(a->pkg, b->pkg);
  if (c) { return c; }
  c = kind_rank(a->decl) - kind_rank(b->decl);
  if (c) { return c; }
  return string_compare(entry_name(a->decl), entry_name(b->decl));
}

static void lower_anchor(DocBuf *b, String s) {
  size_t i;
  for (i = 0; i < s.size; i++) {
    char c = s.c_str[i];
    if (c >= 'A' && c <= 'Z') { c = (char) (c - 'A' + 'a'); }
    buf_put(b, &c, 1);
  }
}

static void doc_member_var(DocBuf *out, Node *v) {
  int i;
  for (i = 0; i < v->as.var.decls.count; i++) {
    Node *d = v->as.var.decls.items[i];
    DocBuf row = {0};
    DocBuf sum = {0};
    put_modifiers(&row, v->as.var.flags);
    buf_str(&row, (v->as.var.flags & MOD_CONST) ? "const " : "var ");
    put_typed_name(&row, d->as.vardecl.name, d->as.vardecl.type, d->as.vardecl.init);
    doc_summary(&sum, v);
    buf_str(out, "| `");
    buf_str(out, row.data);
    buf_str(out, "` | ");
    if (sum.size) { buf_str(out, sum.data); }
    buf_str(out, " |\n");
    buf_free(&row);
    buf_free(&sum);
  }
}

static void doc_class(DocBuf *out, Node *c) {
  NodeList *members = class_members(c);
  String name = class_name(c);
  DocBuf sig = {0};
  int i, shown;

  buf_str(out, "## ");
  buf_string(out, name);
  buf_str(out, "\n\n```as\n");
  put_class_sig(&sig, c);
  buf_str(out, sig.data);
  buf_str(out, "\n```\n\n");
  buf_free(&sig);
  doc_render(out, c, 2);

  if (!members) { return; }

  shown = 0;
  for (i = 0; i < members->count; i++) {
    Node *m = members->items[i];
    if (m->type == NODE_VAR && doc_visible(m->as.var.flags)) { shown++; }
  }
  if (shown) {
    buf_str(out, "### Properties\n\n| Member | Description |\n|---|---|\n");
    for (i = 0; i < members->count; i++) {
      Node *m = members->items[i];
      if (m->type == NODE_VAR && doc_visible(m->as.var.flags)) { doc_member_var(out, m); }
    }
    buf_str(out, "\n");
  }

  shown = 0;
  for (i = 0; i < members->count; i++) {
    Node *m = members->items[i];
    if (m->type == NODE_FUNCTION && (doc_visible(m->as.function.flags) || c->type == NODE_INTERFACE) &&
        !doc_hidden_name(m->as.function.name)) { shown++; }
  }
  if (shown) {
    buf_str(out, "### Methods\n\n");
    for (i = 0; i < members->count; i++) {
      Node *m = members->items[i];
      DocBuf msig = {0};
      if (m->type != NODE_FUNCTION) { continue; }
      if (!(doc_visible(m->as.function.flags) || c->type == NODE_INTERFACE)) { continue; }
      if (doc_hidden_name(m->as.function.name)) { continue; }
      buf_str(out, "#### ");
      if (string_equal(m->as.function.name, name)) { buf_str(out, "constructor "); }
      buf_string(out, name);
      if (!string_equal(m->as.function.name, name)) {
        buf_str(out, ".");
        buf_string(out, m->as.function.name);
      }
      buf_str(out, "\n\n```as\n");
      put_function_sig(&msig, m);
      buf_str(out, msig.data);
      buf_str(out, "\n```\n\n");
      buf_free(&msig);
      doc_render(out, m, 4);
    }
  }
}

static void doc_function(DocBuf *out, Node *f) {
  DocBuf sig = {0};
  buf_str(out, "## ");
  buf_string(out, f->as.function.name);
  buf_str(out, "()\n\n```as\n");
  put_function_sig(&sig, f);
  buf_str(out, sig.data);
  buf_str(out, "\n```\n\n");
  buf_free(&sig);
  doc_render(out, f, 2);
}

static void doc_variable(DocBuf *out, Node *v) {
  int i;
  for (i = 0; i < v->as.var.decls.count; i++) {
    Node *d = v->as.var.decls.items[i];
    DocBuf sig = {0};
    buf_str(out, "## ");
    buf_string(out, d->as.vardecl.name);
    buf_str(out, "\n\n```as\n");
    put_modifiers(&sig, v->as.var.flags);
    buf_str(&sig, (v->as.var.flags & MOD_CONST) ? "const " : "var ");
    put_typed_name(&sig, d->as.vardecl.name, d->as.vardecl.type, d->as.vardecl.init);
    buf_str(out, sig.data);
    buf_str(out, "\n```\n\n");
    buf_free(&sig);
    doc_render(out, v, 2);
  }
}

/* str_x / num_x helper functions are the methods of String and Number. */
static DocSet doc_str_methods;
static DocSet doc_num_methods;

static void doc_set_add(DocSet *s, String pkg, Node *decl) {
  if (s->count == s->cap) {
    s->cap = s->cap ? s->cap * 2 : 64;
    s->items = realloc(s->items, sizeof(DocEntry) * (size_t) s->cap);
  }
  s->items[s->count].pkg = pkg;
  s->items[s->count].decl = decl;
  s->count++;
}

static void doc_collect_list(DocSet *set, String pkg, NodeList *l) {
  int i;
  for (i = 0; i < l->count; i++) {
    Node *n = l->items[i];
    if (n->type == NODE_CLASS || n->type == NODE_INTERFACE ||
        n->type == NODE_FUNCTION || n->type == NODE_VAR) {
      if (doc_visible(entry_flags(n)) && !doc_hidden_name(entry_name(n))) {
        String nm = entry_name(n);
        if (n->type == NODE_FUNCTION && string_starts_with(nm, "str_")) { doc_set_add(&doc_str_methods, pkg, n); }
        else if (n->type == NODE_FUNCTION && string_starts_with(nm, "num_")) { doc_set_add(&doc_num_methods, pkg, n); }
        else if (n->type == NODE_FUNCTION && string_starts_with(nm, "String_")) { doc_set_add(&doc_str_methods, pkg, n); }
        else { doc_set_add(set, pkg, n); }
      }
    }
  }
}

static void doc_collect(DocSet *set, Node *program) {
  NodeList *top = &program->as.program.body;
  String pkg = GetStr("");
  int i;
  for (i = 0; i < top->count; i++) {
    Node *n = top->items[i];
    if (n->type == NODE_PACKAGE) {
      pkg = n->as.package.name;
      if (n->as.package.body) {
        doc_collect_list(set, pkg, &n->as.package.body->as.block.stmts);
        pkg = GetStr("");
      }
    } else {
      NodeList one = { &top->items[i], 1, 1 };
      doc_collect_list(set, pkg, &one);
    }
  }
}

static int doc_mkdirs(const char *path) {
  char tmp[CHERRY_PATHMAX];
  char *p;
  snprintf(tmp, sizeof tmp, "%s", path);
  for (p = tmp + 1; *p; p++) {
    if (*p == '/') {
      *p = '\0';
      mkdir(tmp, 0777);
      *p = '/';
    }
  }
  return mkdir(tmp, 0777) == 0 || access(path, F_OK) == 0;
}

static int doc_write(const char *dir, const char *name, DocBuf *b) {
  char path[CHERRY_PATHMAX];
  FILE *fp;
  snprintf(path, sizeof path, "%s/%s", dir, name);
  fp = fopen(path, "wb");
  if (!fp) { fprintf(stderr, "could not write '%s'\n", path); return 0; }
  fwrite(b->data, 1, b->size, fp);
  fclose(fp);
  return 1;
}

static int path_cmp(const void *a, const void *b) {
  return strcmp(*(char* const*) a, *(char* const*) b);
}

/* Collects every .as file under `path` (a file or a directory), sorted. */
static void doc_find_sources(const char *path, char ***files, int *count, int *cap) {
  struct stat st;
  if (stat(path, &st) != 0) { fprintf(stderr, "could not open '%s'\n", path); return; }
  if (S_ISDIR(st.st_mode)) {
    DIR *d = opendir(path);
    struct dirent *e;
    char **names = NULL;
    int n = 0, c = 0, i;
    if (!d) { return; }
    while ((e = readdir(d))) {
      if (e->d_name[0] == '.') { continue; }
      if (n == c) { c = c ? c * 2 : 16; names = realloc(names, sizeof(char*) * (size_t) c); }
      names[n++] = string_from_cstr(e->d_name).c_str;
    }
    closedir(d);
    qsort(names, (size_t) n, sizeof(char*), path_cmp);
    for (i = 0; i < n; i++) {
      char child[CHERRY_PATHMAX];
      snprintf(child, sizeof child, "%s/%s", path, names[i]);
      doc_find_sources(child, files, count, cap);
      free(names[i]);
    }
    free(names);
    return;
  }
  if (!string_ends_with(string_from_cstr(path), ".as")) { return; }
  if (*count == *cap) {
    *cap = *cap ? *cap * 2 : 32;
    *files = realloc(*files, sizeof(char*) * (size_t) *cap);
  }
  (*files)[(*count)++] = string_from_cstr(path).c_str;
}

static void doc_page_name(DocBuf *b, String pkg) {
  if (pkg.size == 0) { buf_str(b, "global"); } else { buf_string(b, pkg); }
}

/* Documents the str_x / num_x functions as the methods of String / Number. */
static void doc_builtin_methods(DocBuf *out, const char *type, const char *recv, DocSet *set) {
  int i;
  if (!set->count) { return; }
  buf_printf(out, "## %s methods\n\n", type);
  for (i = 0; i < set->count; i++) {
    Node *f = set->items[i].decl;
    DocBuf sig = {0};
    String nm = f->as.function.name;
    int is_static = string_starts_with(nm, "String_");
    size_t skip = is_static ? 7 : 4;
    int first = is_static ? 0 : 1;
    int k;
    buf_printf(out, "#### %s%s%.*s\n\n```as\n", is_static ? type : recv, ".", (int) (nm.size - skip), nm.c_str + skip);
    if (is_static) { buf_str(&sig, "public static function "); } else { buf_str(&sig, "public function "); }
    buf_put(&sig, nm.c_str + skip, nm.size - skip);
    buf_str(&sig, "(");
    for (k = first; k < f->as.function.params.count; k++) {
      Node *p = f->as.function.params.items[k];
      if (k > first) { buf_str(&sig, ", "); }
      if (p->as.param.rest) { buf_str(&sig, "..."); }
      put_typed_name(&sig, p->as.param.name, p->as.param.type, p->as.param.value);
    }
    buf_str(&sig, ")");
    if (f->as.function.rettype.size) { buf_str(&sig, ":"); buf_string(&sig, f->as.function.rettype); }
    buf_str(out, sig.data);
    buf_str(out, "\n```\n\n");
    buf_free(&sig);
    doc_render(out, f, 4);
  }
}

/* Generates the API reference of `inputs` into `outdir`. */
static int cherry_doc(const char **inputs, int ninputs, const char *outdir) {
  Arena arena;
  Node *root;
  DocSet set = {0};
  char **files = NULL;
  int nfiles = 0, cfiles = 0;
  int i, ok = 1;
  DocBuf index = {0};
  int page_count = 0;

  for (i = 0; i < ninputs; i++) { doc_find_sources(inputs[i], &files, &nfiles, &cfiles); }
  if (nfiles == 0) { fprintf(stderr, "no .as sources found\n"); return 0; }

  arena_init(&arena, cherry_mem, sizeof(cherry_mem));
  root = program_new(&arena);
  (void) root;

  for (i = 0; i < nfiles && ok; i++) {
    char *src = cherry_readfile(files[i]);
    Parser p;
    Node *prog;
    if (!src) { fprintf(stderr, "could not open '%s'\n", files[i]); ok = 0; break; }
    parser_init(&p, &arena, src);
    p.keep_docs = 1;
    prog = parser_parse(&p);
    if (!prog) {
      fprintf(stderr, "%s:%d: %s\n", files[i], p.line, p.error);
      ok = 0;
    } else {
      doc_collect(&set, prog);
    }
    free(src);
  }
  if (!ok) { return 0; }

  qsort(set.items, (size_t) set.count, sizeof(DocEntry), entry_cmp);
  if (!doc_mkdirs(outdir)) { fprintf(stderr, "could not create '%s'\n", outdir); return 0; }

  buf_str(&index, "---\ntitle: API Reference\nnav_order: 6\nhas_children: true\npermalink: /api/\n---\n\n");
  buf_str(&index, "# API Reference\n\nGenerated from the doc comments of the standard library. ");
  buf_str(&index, "Every comment written right above a declaration is its documentation.\n\n");
  buf_str(&index, "| Package | Contents |\n|---|---|\n");

  i = 0;
  while (i < set.count) {
    String pkg = set.items[i].pkg;
    int j = i;
    DocBuf page = {0};
    DocBuf name = {0};
    DocBuf names = {0};
    int items = 0;

    while (j < set.count && string_equal(set.items[j].pkg, pkg)) { j++; }
    doc_page_name(&name, pkg);

    page_count++;
    buf_printf(&page, "---\ntitle: %s\nparent: API Reference\nnav_order: %d\n---\n\n", name.data, page_count);
    buf_printf(&page, "# %s\n\n", pkg.size ? "package " : "");
    if (pkg.size) { page.size -= 2; page.data[page.size] = '\0'; buf_str(&page, "`"); buf_string(&page, pkg); buf_str(&page, "`\n\n"); }
    else { page.size = page.size - 3; page.data[page.size] = '\0'; buf_str(&page, "# Global scope\n\n"); }

    buf_str(&page, "| Name | Kind | Summary |\n|---|---|---|\n");
    {
      int k;
      for (k = i; k < j; k++) {
        Node *d = set.items[k].decl;
        DocBuf sum = {0};
        doc_summary(&sum, d);
        buf_str(&page, "| [");
        buf_string(&page, entry_name(d));
        buf_str(&page, "](#");
        lower_anchor(&page, entry_name(d));
        buf_printf(&page, ") | %s | ", entry_kind(d));
        if (sum.size) { buf_str(&page, sum.data); }
        buf_str(&page, " |\n");
        buf_free(&sum);
        if (items < 6 && (d->type == NODE_CLASS || d->type == NODE_INTERFACE)) {
          if (names.size) { buf_str(&names, ", "); }
          buf_string(&names, entry_name(d));
          items++;
        }
      }
    }
    buf_str(&page, "\n");

    {
      int k;
      for (k = i; k < j; k++) {
        Node *d = set.items[k].decl;
        switch (d->type) {
          case NODE_CLASS: case NODE_INTERFACE: doc_class(&page, d); break;
          case NODE_FUNCTION: doc_function(&page, d); break;
          default: doc_variable(&page, d); break;
        }
      }
    }

    if (pkg.size == 0 || string_equal_cstr(pkg, "cherry")) {
      doc_builtin_methods(&page, "String", "string", &doc_str_methods);
      doc_builtin_methods(&page, "Number", "number", &doc_num_methods);
    }
    buf_str(&name, ".md");
    ok &= doc_write(outdir, name.data, &page);
    name.size -= 3;
    name.data[name.size] = '\0';
    buf_printf(&index, "| [%s](%s.md) | %s%s |\n", name.data, name.data,
      names.size ? names.data : "functions and constants", (j - i > items && names.size) ? ", ..." : "");

    buf_free(&page);
    buf_free(&name);
    buf_free(&names);
    i = j;
  }

  ok &= doc_write(outdir, "index.md", &index);
  buf_free(&index);
  for (i = 0; i < nfiles; i++) { free(files[i]); }
  free(files);
  free(set.items);
  if (ok) { printf("generated %d page(s) in %s\n", page_count, outdir); }
  return ok;
}
