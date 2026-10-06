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
#include "cherry_walk.c"
#include "cherry_parser.c"
#include "cherry_sema.c"
#include "cherry_wasm.c"
#include "cherry_codegen.c"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <dirent.h>
#include <unistd.h>

#include "cherry_lib.inc"

#define CHERRY_ARENA_SIZE (64 * 1024 * 1024)
static unsigned char cherry_mem[CHERRY_ARENA_SIZE];

static Node* program_new(Arena *a) {
  return node_new(a, NODE_PROGRAM, 1);
}

static char* cherry_readfile(const char *path) {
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

static int parse_source(Arena *a, Node *master, const char *src, const char *name, int is_lib) {
  Parser p;
  Node *prog;
  int i;
  ast_cur_file = ast_add_file(name);
  parser_init(&p, a, src);
  if (!is_lib) { parser_set_dir(&p, name); }
  prog = parser_parse(&p);
  if (!prog) {
    fprintf(stderr, "%s:%d: error: %s\n", name, p.line, p.error);
    ast_cur_file = 0;
    return 0;
  }
  for (i = 0; i < prog->as.program.body.count; i++) {
    prog->as.program.body.items[i]->is_lib = is_lib;
    nodelist_push(a, &master->as.program.body, prog->as.program.body.items[i]);
  }
  ast_cur_file = 0;
  return 1;
}

#define MAX_ROOTS 32
#define MAX_FILES 1024

typedef struct Loader {
  Arena *arena;
  Node *master;
  char *roots[MAX_ROOTS];
  int nroots;
  char *paths[MAX_FILES];
  int starts[MAX_FILES];
  int nfiles;
  char **idents;
  int nidents;
  int cidents;
  int scanned;
  int cur;
  int local;
  int errors;
  int hint;
} Loader;

static void idents_add(Loader *L, const char *s, int n) {
  int i;
  char *copy;
  for (i = 0; i < L->nidents; i++) {
    if ((int) strlen(L->idents[i]) == n && memcmp(L->idents[i], s, (size_t) n) == 0) { return; }
  }
  if (L->nidents == L->cidents) {
    L->cidents = L->cidents ? L->cidents * 2 : 256;
    L->idents = realloc(L->idents, sizeof(char*) * (size_t) L->cidents);
  }
  copy = malloc((size_t) n + 1);
  memcpy(copy, s, (size_t) n);
  copy[n] = '\0';
  L->idents[L->nidents++] = copy;
}

static int idents_has(Loader *L, const char *name) {
  int i;
  for (i = 0; i < L->nidents; i++) { if (strcmp(L->idents[i], name) == 0) { return 1; } }
  return 0;
}

static char* path_real(const char *path) {
  char *r = realpath(path, NULL);
  return r ? r : strdup(path);
}

static int path_loaded(Loader *L, const char *real) {
  int i;
  for (i = 0; i < L->nfiles; i++) { if (strcmp(L->paths[i], real) == 0) { return 1; } }
  return 0;
}

static const char* file_of(Loader *L, int idx) {
  int i;
  for (i = L->nfiles - 1; i > 0; i--) { if (L->starts[i] <= idx) { break; } }
  return L->paths[i < 0 ? 0 : i];
}

/* Parses one user file into the program; a file already loaded is skipped. */
static int load_file(Loader *L, const char *path) {
  char *real = path_real(path);
  char *src;
  Lexer lx;
  Token t;
  int start = L->master->as.program.body.count, ok;
  if (path_loaded(L, real)) { free(real); return 1; }
  if (L->nfiles == MAX_FILES) { fprintf(stderr, "too many source files\n"); free(real); return 0; }
  src = cherry_readfile(path);
  if (!src) { fprintf(stderr, "could not open '%s'\n", path); free(real); return 0; }
  L->paths[L->nfiles] = real;
  L->starts[L->nfiles++] = start;
  lexer_init(&lx, src);
  while ((t = lexer_next(&lx)).type != TOK_EOF) {
    if (t.type == TOK_IDENT) { idents_add(L, t.start, t.length); }
  }
  ok = parse_source(L->arena, L->master, src, path, 0);
  free(src);
  return ok;
}

static int is_decl_of(Node *st, String name) {
  switch (st->type) {
    case NODE_CLASS: return string_equal(st->as.class_.name, name);
    case NODE_INTERFACE: return string_equal(st->as.interface_.name, name);
    case NODE_FUNCTION: return string_equal(st->as.function.name, name);
    case NODE_VAR: {
      int k;
      for (k = 0; k < st->as.var.decls.count; k++) { if (string_equal(st->as.var.decls.items[k]->as.vardecl.name, name)) { return 1; } }
      return 0;
    }
    case NODE_NAMESPACE: return string_equal(st->as.import.name, name);
    default: return 0;
  }
}

/* Whether the program already declares `name` in package `pkg` (empty: the unnamed package). */
static int declared(Loader *L, String pkg, String name) {
  NodeList *items = &L->master->as.program.body;
  int i, j;
  for (i = 0; i < items->count; i++) {
    Node *n = items->items[i];
    if (n->type == NODE_PACKAGE) {
      NodeList *st;
      if (!string_equal(n->as.package.name, pkg) || !n->as.package.body) { continue; }
      st = &n->as.package.body->as.block.stmts;
      for (j = 0; j < st->count; j++) { if (is_decl_of(st->items[j], name)) { return 1; } }
    } else if (pkg.size == 0 && is_decl_of(n, name)) { return 1; }
  }
  return 0;
}

static int package_declared(Loader *L, String pkg, int lib_only) {
  NodeList *items = &L->master->as.program.body;
  int i;
  for (i = 0; i < items->count; i++) {
    Node *n = items->items[i];
    if (n->type == NODE_PACKAGE && string_equal(n->as.package.name, pkg) && (!lib_only || n->is_lib)) { return 1; }
  }
  return 0;
}

static int declared_lib(Loader *L, String pkg, String name) {
  NodeList *items = &L->master->as.program.body;
  int i, j;
  for (i = 0; i < items->count; i++) {
    Node *n = items->items[i];
    if (!n->is_lib) { continue; }
    if (n->type == NODE_PACKAGE) {
      NodeList *st;
      if (!string_equal(n->as.package.name, pkg) || !n->as.package.body) { continue; }
      st = &n->as.package.body->as.block.stmts;
      for (j = 0; j < st->count; j++) { if (is_decl_of(st->items[j], name)) { return 1; } }
    } else if (pkg.size == 0 && is_decl_of(n, name)) { return 1; }
  }
  return 0;
}

static void path_of(char *out, size_t n, const char *root, String pkg, const char *tail) {
  size_t len = (size_t) snprintf(out, n, "%s/", root), i;
  if (len >= n) { len = n - 1; }
  for (i = 0; i < pkg.size && len + 2 < n; i++) { out[len++] = pkg.c_str[i] == '.' ? '/' : pkg.c_str[i]; }
  out[len] = '\0';
  strncat(out, tail, n - len - 1);
}

static int cmp_str(const void *a, const void *b) {
  return strcmp(*(char* const*) a, *(char* const*) b);
}

/* The names of the .as files directly in `dir`, sorted. */
static int list_dir(const char *dir, char ***names) {
  DIR *d = opendir(dir);
  struct dirent *e;
  int n = 0, cap = 0;
  *names = NULL;
  if (!d) { return -1; }
  while ((e = readdir(d))) {
    size_t len = strlen(e->d_name);
    if (len < 4 || strcmp(e->d_name + len - 3, ".as") != 0 || e->d_name[0] == '.') { continue; }
    if (n == cap) { cap = cap ? cap * 2 : 16; *names = realloc(*names, sizeof(char*) * (size_t) cap); }
    (*names)[n++] = strdup(e->d_name);
  }
  closedir(d);
  qsort(*names, (size_t) n, sizeof(char*), cmp_str);
  return n;
}

static void list_free(char **names, int n) {
  int i;
  for (i = 0; i < n; i++) { free(names[i]); }
  free(names);
}

static int list_dir_exists(const char *dir) {
  DIR *d = opendir(dir);
  if (!d) { return 0; }
  closedir(d);
  return 1;
}

static void import_error(Loader *L, Node *n, String name, String pkg, String cls) {
  char rel[1024], roots[2048];
  int i;
  size_t len = 0;
  path_of(rel, sizeof rel, "", pkg, "");
  if (!L->local) {
    L->hint = 1;
    return;
  }
  for (i = 0; i < L->nroots; i++) {
    len += (size_t) snprintf(roots + len, sizeof roots - len, "%s%s", i ? ", " : "", L->roots[i]);
    if (len >= sizeof roots) { break; }
  }
  fprintf(stderr, "%s:%d: error: import %s: file %s%s%s.as not found next to the program (searched: %s)\n",
    file_of(L, L->cur), n->line, name.c_str, rel + 1, rel[1] ? "/" : "", cls.c_str, roots);
  L->errors++;
}

static void import_one(Loader *L, Node *n) {
  String name = n->as.import.name;
  int dot = -1, k, i;
  String pkg, cls;
  char path[2048];
  for (k = 0; k < (int) name.size; k++) { if (name.c_str[k] == '.') { dot = k; } }
  if (dot <= 0) { return; }
  pkg = string_from_parts(name.c_str, (size_t) dot);
  cls = string_from_parts(name.c_str + dot + 1, name.size - (size_t) dot - 1);
  if (string_equal_cstr(cls, "*")) {
    if (!L->local) { return; }
    for (i = 0; i < L->nroots; i++) {
      char **names;
      int cnt, j;
      path_of(path, sizeof path, L->roots[i], pkg, "");
      cnt = list_dir(path, &names);
      if (cnt >= 0) {
        for (j = 0; j < cnt; j++) {
          char file[4096];
          snprintf(file, sizeof file, "%s/%s", path, names[j]);
          if (!load_file(L, file)) { L->errors++; break; }
        }
        list_free(names, cnt);
        return;
      }
    }
    if (!package_declared(L, pkg, 0)) { import_error(L, n, name, pkg, cls); }
    return;
  }
  if (declared(L, pkg, cls)) { return; }
  if (!L->local) {
    if (!package_declared(L, pkg, 0)) { import_error(L, n, name, pkg, cls); }
    return;
  }
  for (i = 0; i < L->nroots; i++) {
    path_of(path, sizeof path, L->roots[i], pkg, "");
    snprintf(path + strlen(path), sizeof path - strlen(path), "/%s.as", cls.c_str);
    if (access(path, R_OK) == 0) {
      if (!load_file(L, path)) { L->errors++; }
      return;
    }
  }
  if (!package_declared(L, pkg, 1)) { import_error(L, n, name, pkg, cls); }
}

static int import_visit(Node *n, void *ud) {
  if (((Loader*) ud)->local && ((Loader*) ud)->errors) { return 1; }
  if (n->type == NODE_IMPORT) { import_one((Loader*) ud, n); return 1; }
  return n->type == NODE_FUNCTION;
}

static void scan_imports(Loader *L) {
  NodeList *items = &L->master->as.program.body;
  while (L->scanned < items->count && (!L->errors || !L->local)) {
    L->cur = L->scanned;
    ast_walk(items->items[L->scanned++], import_visit, L);
  }
}

static int load_dir_siblings(Loader *L, const char *dir, String pkg, int warn) {
  char **names;
  int cnt = list_dir(dir, &names), i, n = 0;
  if (cnt < 0) { return 0; }
  for (i = 0; i < cnt; i++) {
    char file[4096], base[512];
    size_t len = strlen(names[i]) - 3;
    char *real;
    memcpy(base, names[i], len);
    base[len] = '\0';
    snprintf(file, sizeof file, "%s/%s", dir, names[i]);
    real = path_real(file);
    if (path_loaded(L, real)) { free(real); continue; }
    if (!idents_has(L, base)) { free(real); continue; }
    if (declared(L, pkg, string_from_cstr(base))) {
      if (warn && declared_lib(L, pkg, string_from_cstr(base))) {
        fprintf(stderr, "%s/%s: warning: ignored: the standard library already defines %s\n", dir, names[i], base);
      }
      free(real);
      continue;
    }
    if (!load_file(L, file)) { L->errors++; free(real); break; }
    n++;
    free(real);
  }
  list_free(names, cnt);
  return n;
}

/* Loads, from the folder of the entry file, each file named by an identifier of the program. */
static void load_siblings(Loader *L) {
  int again = 1;
  while (again && !L->errors) {
    NodeList *items = &L->master->as.program.body;
    int i, n = 0;
    again = 0;
    n += load_dir_siblings(L, L->roots[0], GetStr(""), 1);
    for (i = 0; i < items->count; i++) {
      Node *p = items->items[i];
      char dir[2048];
      int r;
      if (p->type != NODE_PACKAGE || p->is_lib || p->as.package.name.size == 0) { continue; }
      for (r = 0; r < L->nroots; r++) {
        path_of(dir, sizeof dir, L->roots[r], p->as.package.name, "");
        if (list_dir_exists(dir)) { n += load_dir_siblings(L, dir, p->as.package.name, 0); break; }
      }
    }
    if (n) { again = 1; }
    scan_imports(L);
  }
}

static void add_root(Loader *L, const char *dir, size_t n) {
  if (L->nroots == MAX_ROOTS || n == 0) { return; }
  L->roots[L->nroots] = malloc(n + 1);
  memcpy(L->roots[L->nroots], dir, n);
  L->roots[L->nroots++][n] = '\0';
}

static void load_imports(Loader *L, const char *input, const char *incs) {
  const char *slash = strrchr(input, '/');
  if (!slash) { add_root(L, ".", 1); }
  else if (slash == input) { add_root(L, "/", 1); }
  else { add_root(L, input, (size_t) (slash - input)); }
  while (incs && *incs) {
    const char *end = strchr(incs, ':');
    size_t n = end ? (size_t) (end - incs) : strlen(incs);
    add_root(L, incs, n);
    incs += n + (end ? 1 : 0);
  }
  scan_imports(L);
  load_siblings(L);
}

/* Parse the builtin library plus the input file and type-check them. */
static void cherry_frontend(Arena *arena, Node **root, const char *input, int folder, const char *incs, int *errors) {
  static Loader L;
  *errors = 0;
  arena_init(arena, cherry_mem, sizeof(cherry_mem));
  *root = program_new(arena);
  if (!parse_source(arena, *root, (const char*) cherry_lib_src, "<cherry>", 1)) { *errors = 1; return; }
  memset(&L, 0, sizeof L);
  L.arena = arena;
  L.master = *root;
  L.scanned = (*root)->as.program.body.count;
  if (!load_file(&L, input)) { *errors = 1; return; }
  L.local = folder;
  if (folder) { load_imports(&L, input, incs); }
  else { scan_imports(&L); }
  if (L.errors && folder) { *errors = L.errors; return; }
  *errors = L.errors + sema_run(arena, *root, input);
  if (!folder && L.hint && *errors) { fprintf(stderr, "%s: note: to import local files run the program as a folder: cherry run <folder>\n", input); }
}
