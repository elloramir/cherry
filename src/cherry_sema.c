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

#include <stdarg.h>
#include <stdio.h>
#include <string.h>

typedef enum {
  TYPE_VOID, TYPE_BOOL, TYPE_INT, TYPE_UINT, TYPE_NUMBER,
  TYPE_STRING, TYPE_OBJECT, TYPE_FUNCTION, TYPE_ARRAY,
  TYPE_NULL, TYPE_CLASS, TYPE_UNKNOWN, TYPE_ANY
} TypeKind;

typedef struct Type Type;
typedef struct ClassInfo ClassInfo;
typedef struct Field Field;
typedef struct Method Method;

struct Field {
  String name;
  Type *type;
  int offset;
  int flags;
  int global_index;
  int has_const;
  double const_value;
  Node *init;
  Node *decl;
  Type *owner;
};

struct Method {
  String name;
  Type *type;
  Node *decl;
  Node *pkgnode;
  int flags;
  int slot;
  int func_index;
  Type *owner;
};

struct ClassInfo {
  Type *type;
  Type *super;
  Field *fields;
  int field_count;
  int field_cap;
  Method *methods;
  int method_count;
  int method_cap;
  int size;
  int id;
  int vtable_base;
  int vtable_size;
  int is_interface;
  int dynamic;
  int structured;
  Node *node;
  Node *pkgnode;
  Type **ifaces;
  int iface_count;
  int iface_cap;
};

struct Type {
  TypeKind kind;
  String name;
  ClassInfo *info;
  String pkg;
  Type *value_of;
  int is_lib;
  int declared;
  int line;
};

typedef enum { SYM_VAR, SYM_CONST, SYM_PARAM, SYM_FUNC, SYM_CLASS } SymKind;

typedef struct Symbol {
  String name;
  SymKind kind;
  Type *type;
  Node *decl;
  Node *pkgnode;
  int flags;
} Symbol;

typedef struct Scope {
  struct Scope *parent;
  Symbol **syms;
  int count;
  int cap;
  int is_var_scope;
  int open_mark;
} Scope;

/* The Object class: root of every class, and where interfaces find toString() and friends. */
static Type *g_object_type;

typedef struct PendingInst {
  Type *t;
  Node *tmpl;
  Node *pkg;
  String arg;
} PendingInst;

typedef struct Sema {
  Arena *arena;
  const char *filename;
  Scope *scope;
  Type **types;
  int type_count;
  int type_cap;
  Type *ret;
  Type *self;
  String *slots;
  int nslots;
  int cslots;
  Node **templates;
  int ntemplates;
  int ctem;
  NodeList *cur_tp;
  String *cur_ta;
  Type *elem_type;
  int errors;
  int fn_depth;
  int in_callee;
  int in_lib;
  int cur_line;
  Node *cur_pkgnode;
  String cur_pkg;
  String *imports;
  int nimports;
  String *pkg_defs;
  int npkg_defs;
  int cpkg_defs;
  String *ns_names;
  int nns;
  int cns;
  String *open_ns;
  int nopen;
  int copen;
  Node **tmpl_pkg;
  int in_decl;
  int in_static;
  int in_ctor;
  int in_assign_target;
  int ambiguous;
  int quiet;
  struct InferSet *collect;
  int collect_init_only;
  PendingInst *pending;
  int npending;
  int cpending;
} Sema;

NodeList sema_inst_list;

static Type t_void    = { TYPE_VOID,     GetStr("void"), NULL };
static Type t_bool    = { TYPE_BOOL,     GetStr("Boolean"), NULL };
static Type t_int     = { TYPE_INT,      GetStr("int"), NULL };
static Type t_uint    = { TYPE_UINT,     GetStr("uint"), NULL };
static Type t_number  = { TYPE_NUMBER,   GetStr("Number"), NULL };
static Type t_string  = { TYPE_STRING,   GetStr("String"), NULL };
static Type t_object  = { TYPE_OBJECT,   GetStr("Object"), NULL };
static Type t_func    = { TYPE_FUNCTION, GetStr("Function"), NULL };
static Type t_array   = { TYPE_ARRAY,    GetStr("Array"), NULL };
static Type t_null    = { TYPE_NULL,     GetStr("null"), NULL };
static Type t_unknown = { TYPE_UNKNOWN,  GetStr("*"), NULL };
static Type t_any     = { TYPE_ANY,      GetStr("*"), NULL };

static Type* sema_expr(Sema *s, Node *n);
static Type* sema_expr_impl(Sema *s, Node *n);

static int simple_ref(Node *n) {
  return n->type == NODE_IDENT || n->type == NODE_THIS || (n->type == NODE_MEMBER && simple_ref(n->as.member.obj));
}
static void sema_stmt(Sema *s, Node *n);
static void sema_decl(Sema *s, Node *n);

static void sema_error(Sema *s, Node *n, const char *fmt, ...) {
  va_list ap;
  char msg[256];
  if (s->quiet) { return; }
  va_start(ap, fmt);
  vsnprintf(msg, sizeof(msg), fmt, ap);
  va_end(ap);
  fprintf(stderr, "%s:%d: error: %s\n", ast_file_of(n, s->filename), n ? n->line : 0, msg);
  s->errors++;
}

static int types_numeric(Type *t) {
  return t->kind == TYPE_INT || t->kind == TYPE_UINT || t->kind == TYPE_NUMBER;
}

static Type* builtin_type(String name) {
  if (string_equal_cstr(name, "void"))     return &t_void;
  if (string_equal_cstr(name, "int"))      return &t_int;
  if (string_equal_cstr(name, "uint"))     return &t_uint;
  if (string_equal_cstr(name, "Number"))   return &t_number;
  if (string_equal_cstr(name, "String"))   return &t_string;
  if (string_equal_cstr(name, "Boolean"))  return &t_bool;

  if (string_equal_cstr(name, "Function")) return &t_func;


  if (string_equal_cstr(name, "Class"))    return &t_object;
  if (string_equal_cstr(name, "*"))        return &t_any;
  return NULL;
}

static void sema_class(Sema *s, Node *n, int is_interface);
static void set_superclass(Sema *s, Type *ct, Node *n, int is_iface);

static int subst_ident_char(int c) {
  return (c >= '0' && c <= '9') || (c >= 'a' && c <= 'z') ||
         (c >= 'A' && c <= 'Z') || c == '_' || c == '$';
}

static String subst_type(Sema *s, String t) {
  char *buf;
  size_t len = 0, i = 0;
  int k;
  if (!s->cur_tp || t.size == 0) { return t; }
  for (k = 0; k < s->cur_tp->count; k++) {
    if (string_equal(t, s->cur_tp->items[k]->as.ident.name)) { return s->cur_ta[k]; }
  }
  buf = arena_alloc(s->arena, t.size + 1024, 1);
  while (i < t.size) {
    int c = (unsigned char) t.c_str[i];
    if (subst_ident_char(c)) {
      size_t j = i;
      String word;
      int replaced = 0;
      while (j < t.size && subst_ident_char((unsigned char) t.c_str[j])) { j++; }
      word = string_from_parts(t.c_str + i, j - i);
      for (k = 0; k < s->cur_tp->count; k++) {
        if (string_equal(word, s->cur_tp->items[k]->as.ident.name)) {
          memcpy(buf + len, s->cur_ta[k].c_str, s->cur_ta[k].size);
          len += s->cur_ta[k].size;
          replaced = 1;
          break;
        }
      }
      if (!replaced) { memcpy(buf + len, t.c_str + i, j - i); len += j - i; }
      i = j;
    } else {
      buf[len++] = t.c_str[i++];
    }
  }
  return string_from_parts(buf, len);
}

static Node* clone_subst(Sema *s, Node *n);

static NodeList clone_list(Sema *s, NodeList *l) {
  NodeList r = {0};
  int i;
  for (i = 0; i < l->count; i++) { nodelist_push(s->arena, &r, clone_subst(s, l->items[i])); }
  return r;
}

static Node* clone_subst(Sema *s, Node *n) {
  Node *c;
  int i;
  if (!n) { return NULL; }
  c = node_new(s->arena, n->type, n->line);
  c->is_lib = n->is_lib;
  switch (n->type) {
    case NODE_PROGRAM: c->as.program.body = clone_list(s, &n->as.program.body); break;
    case NODE_PACKAGE:
      c->as.package.name = n->as.package.name;
      c->as.package.body = clone_subst(s, n->as.package.body);
      break;
    case NODE_IMPORT: c->as.import.name = n->as.import.name; break;
    case NODE_CLASS:
      c->as.class_.name = n->as.class_.name;
      c->as.class_.flags = n->as.class_.flags;
      c->as.class_.superclass = clone_subst(s, n->as.class_.superclass);
      c->as.class_.interfaces = clone_list(s, &n->as.class_.interfaces);
      c->as.class_.body = clone_subst(s, n->as.class_.body);
      break;
    case NODE_INTERFACE:
      c->as.interface_.name = n->as.interface_.name;
      c->as.interface_.flags = n->as.interface_.flags;
      c->as.interface_.extends = clone_list(s, &n->as.interface_.extends);
      c->as.interface_.body = clone_subst(s, n->as.interface_.body);
      break;
    case NODE_FUNCTION:
      c->is_closure = n->is_closure;
      c->as.function.name = n->as.function.name;
      c->as.function.flags = n->as.function.flags;
      c->as.function.params = clone_list(s, &n->as.function.params);
      c->as.function.rettype = subst_type(s, n->as.function.rettype);
      c->as.function.body = clone_subst(s, n->as.function.body);
      break;
    case NODE_VAR:
      c->as.var.flags = n->as.var.flags;
      c->as.var.decls = clone_list(s, &n->as.var.decls);
      break;
    case NODE_VARDECL:
      c->as.vardecl.name = n->as.vardecl.name;
      c->as.vardecl.type = subst_type(s, n->as.vardecl.type);
      c->as.vardecl.init = clone_subst(s, n->as.vardecl.init);
      break;
    case NODE_PARAM:
      c->as.param.name = n->as.param.name;
      c->as.param.type = subst_type(s, n->as.param.type);
      c->as.param.rest = n->as.param.rest;
      c->as.param.value = clone_subst(s, n->as.param.value);
      break;
    case NODE_BLOCK: c->as.block.stmts = clone_list(s, &n->as.block.stmts); break;
    case NODE_EXPRSTMT: c->as.exprstmt.expr = clone_subst(s, n->as.exprstmt.expr); break;
    case NODE_IF:
      c->as.if_.cond = clone_subst(s, n->as.if_.cond);
      c->as.if_.then_ = clone_subst(s, n->as.if_.then_);
      c->as.if_.else_ = clone_subst(s, n->as.if_.else_);
      break;
    case NODE_WHILE:
      c->as.while_.cond = clone_subst(s, n->as.while_.cond);
      c->as.while_.body = clone_subst(s, n->as.while_.body);
      break;
    case NODE_DO:
      c->as.do_.body = clone_subst(s, n->as.do_.body);
      c->as.do_.cond = clone_subst(s, n->as.do_.cond);
      break;
    case NODE_FOR:
      c->as.for_.init = clone_subst(s, n->as.for_.init);
      c->as.for_.cond = clone_subst(s, n->as.for_.cond);
      c->as.for_.update = clone_subst(s, n->as.for_.update);
      c->as.for_.body = clone_subst(s, n->as.for_.body);
      break;
    case NODE_FORIN:
      c->as.forin.decl = clone_subst(s, n->as.forin.decl);
      c->as.forin.iter = clone_subst(s, n->as.forin.iter);
      c->as.forin.body = clone_subst(s, n->as.forin.body);
      c->as.forin.each = n->as.forin.each;
      break;
    case NODE_SWITCH:
      c->as.switch_.disc = clone_subst(s, n->as.switch_.disc);
      c->as.switch_.cases = clone_list(s, &n->as.switch_.cases);
      break;
    case NODE_CASE:
      c->as.case_.test = clone_subst(s, n->as.case_.test);
      c->as.case_.body = clone_list(s, &n->as.case_.body);
      break;
    case NODE_BREAK: case NODE_CONTINUE: c->as.jump.label = n->as.jump.label; break;
    case NODE_RETURN: c->as.ret.value = clone_subst(s, n->as.ret.value); break;
    case NODE_THROW: c->as.throw_.value = clone_subst(s, n->as.throw_.value); break;
    case NODE_TRY:
      c->as.try_.body = clone_subst(s, n->as.try_.body);
      c->as.try_.catches = clone_list(s, &n->as.try_.catches);
      c->as.try_.finally_ = clone_subst(s, n->as.try_.finally_);
      break;
    case NODE_CATCH:
      c->as.catch_.name = n->as.catch_.name;
      c->as.catch_.type = subst_type(s, n->as.catch_.type);
      c->as.catch_.body = clone_subst(s, n->as.catch_.body);
      break;
    case NODE_LABEL:
      c->as.label.name = n->as.label.name;
      c->as.label.target = clone_subst(s, n->as.label.target);
      break;
    case NODE_NUMBER: c->as.number.value = n->as.number.value; break;
    case NODE_STRING: c->as.string.value = n->as.string.value; break;
    case NODE_BOOL: c->as.bool_.value = n->as.bool_.value; break;
    case NODE_IDENT: c->as.ident.name = subst_type(s, n->as.ident.name); break;
    case NODE_UNARY: case NODE_UPDATE:
      c->as.unary.op = n->as.unary.op;
      c->as.unary.prefix = n->as.unary.prefix;
      c->as.unary.operand = clone_subst(s, n->as.unary.operand);
      break;
    case NODE_BINARY: case NODE_LOGICAL:
      c->as.binary.op = n->as.binary.op;
      c->as.binary.left = clone_subst(s, n->as.binary.left);
      c->as.binary.right = clone_subst(s, n->as.binary.right);
      break;
    case NODE_ASSIGN:
      c->as.assign.op = n->as.assign.op;
      c->as.assign.target = clone_subst(s, n->as.assign.target);
      c->as.assign.value = clone_subst(s, n->as.assign.value);
      break;
    case NODE_COND:
      c->as.cond.cond = clone_subst(s, n->as.cond.cond);
      c->as.cond.then_ = clone_subst(s, n->as.cond.then_);
      c->as.cond.else_ = clone_subst(s, n->as.cond.else_);
      break;
    case NODE_SEQ: c->as.seq.items = clone_list(s, &n->as.seq.items); break;
    case NODE_ARRAY:
      c->as.array.items = clone_list(s, &n->as.array.items);
      c->as.array.vtype = subst_type(s, n->as.array.vtype);
      break;
    case NODE_OBJECT: c->as.object.props = clone_list(s, &n->as.object.props); break;
    case NODE_PROPERTY:
      c->as.property.key = n->as.property.key;
      c->as.property.value = clone_subst(s, n->as.property.value);
      break;
    case NODE_CALL:
      c->as.call.callee = clone_subst(s, n->as.call.callee);
      c->as.call.args = clone_list(s, &n->as.call.args);
      break;
    case NODE_NEW:
      c->as.new_.callee = clone_subst(s, n->as.new_.callee);
      c->as.new_.args = clone_list(s, &n->as.new_.args);
      break;
    case NODE_MEMBER:
      c->as.member.obj = clone_subst(s, n->as.member.obj);
      c->as.member.name = n->as.member.name;
      break;
    case NODE_INDEX:
      c->as.index.obj = clone_subst(s, n->as.index.obj);
      c->as.index.index = clone_subst(s, n->as.index.index);
      break;
    default: break;
  }
  (void) i;
  return c;
}

static Type* type_ref_impl(Sema *s, String name, int force_new);

static Type* type_ref(Sema *s, String name) {
  return type_ref_impl(s, name, 0);
}

/* The class declared under `name` in the package being analyzed. */
static Type* type_decl(Sema *s, String name) {
  return type_ref_impl(s, name, 1);
}

/* Switches to a package: its name and the classes its `import` statements make visible. */
static void enter_package(Sema *s, Node *pkg) {
  int i, n = 0;
  s->cur_pkgnode = pkg;
  s->nopen = 0;
  s->cur_pkg.size = 0;
  s->cur_pkg.c_str = NULL;
  s->nimports = 0;
  s->imports = NULL;
  if (!pkg) { return; }
  s->cur_pkg = pkg->as.package.name;
  if (!pkg->as.package.body || pkg->as.package.body->type != NODE_BLOCK) { return; }
  for (i = 0; i < pkg->as.package.body->as.block.stmts.count; i++) {
    if (pkg->as.package.body->as.block.stmts.items[i]->type == NODE_IMPORT) { n++; }
  }
  if (!n) { return; }
  s->imports = arena_alloc(s->arena, sizeof(String) * (size_t) n, ARENA_ALIGN);
  for (i = 0; i < pkg->as.package.body->as.block.stmts.count; i++) {
    Node *st = pkg->as.package.body->as.block.stmts.items[i];
    if (st->type == NODE_IMPORT) { s->imports[s->nimports++] = st->as.import.name; }
  }
}

static Type* find_exact(Sema *s, String pkg, String name) {
  int i;
  for (i = 0; i < s->type_count; i++) {
    if (string_equal(s->types[i]->name, name) && string_equal(s->types[i]->pkg, pkg)) { return s->types[i]; }
  }
  return NULL;
}

/* Position of the dot that separates a package from a class name ("a.b.C" -> 3), or -1. */
static int qualifier_dot(String name) {
  int k, last = -1;
  for (k = 0; k < (int) name.size; k++) {
    if (name.c_str[k] == '.') {
      if (k + 1 < (int) name.size && name.c_str[k + 1] == '<') { break; }
      last = k;
    }
  }
  return last;
}

/* Calls visit(pkg, simple) for every package a plain class name can come from, in priority order. */
typedef void* (*CandidateFn)(Sema *s, String pkg, String name, void *ud);

static void* visible_lookup(Sema *s, String name, CandidateFn fn, void *ud) {
  void *r;
  int i, dot = qualifier_dot(name);
  if (dot >= 0) {
    String pkg = string_from_parts(name.c_str, (size_t) dot);
    String simple = string_from_parts(name.c_str + dot + 1, name.size - (size_t) dot - 1);
    return fn(s, pkg, simple, ud);
  }
  r = fn(s, s->cur_pkg, name, ud);
  if (r) { return r; }
  for (i = 0; i < s->nimports; i++) {
    String imp = s->imports[i];
    size_t pl;
    if (imp.size > 2 && imp.c_str[imp.size - 1] == '*' && imp.c_str[imp.size - 2] == '.') {
      r = fn(s, string_from_parts(imp.c_str, imp.size - 2), name, ud);
    } else {
      int d = qualifier_dot(imp);
      if (d < 0) { continue; }
      pl = (size_t) d;
      if (imp.size - pl - 1 != name.size || memcmp(imp.c_str + pl + 1, name.c_str, name.size) != 0) { continue; }
      r = fn(s, string_from_parts(imp.c_str, pl), name, ud);
    }
    if (r) { return r; }
  }
  return fn(s, GetStr(""), name, ud);
}

static void* cand_type(Sema *s, String pkg, String name, void *ud) {
  Type *t = find_exact(s, pkg, name);
  (void) ud;
  if (t && t->kind == TYPE_CLASS && t->info && t->info->node &&
      !((t->info->node->type == NODE_INTERFACE ? t->info->node->as.interface_.flags : t->info->node->as.class_.flags) & MOD_PUBLIC) &&
      !s->in_lib && !t->is_lib && !string_equal(pkg, s->cur_pkgnode ? s->cur_pkgnode->as.package.name : GetStr(""))) {
    return NULL;
  }
  return t;
}

static Type* resolve_visible(Sema *s, String name) {
  return (Type*) visible_lookup(s, name, cand_type, NULL);
}

static void* cand_template(Sema *s, String pkg, String name, void *ud) {
  int k;
  (void) ud;
  for (k = 0; k < s->ntemplates; k++) {
    if (string_equal(s->templates[k]->as.class_.name, name) && string_equal(s->tmpl_pkg[k] ? s->tmpl_pkg[k]->as.package.name : GetStr(""), pkg)) {
      return (void*) (long) (k + 1);
    }
  }
  return NULL;
}

/* "pkg.Name" for a class, or just "Name" for one in the top level package. */
static String type_fullname(Type *t) {
  if (t->pkg.size == 0) { return t->name; }
  return string_concat(string_concat(t->pkg, GetStr(".")), t->name);
}

static void instantiate_generic(Sema *s, Type *t, Node *tmpl, Node *tmpl_pkg, String arg) {
  NodeList *saved_tp = s->cur_tp;
  String *saved_ta = s->cur_ta;
  String *ta = arena_alloc(s->arena, sizeof(String), ARENA_ALIGN);
  Node *saved_pkg = s->cur_pkgnode;
  int saved_lib = s->in_lib;
  Node *clone;
  t->declared = 1;
  t->is_lib = tmpl->is_lib;
  s->in_lib = tmpl->is_lib;
  ta[0] = arg;
  s->cur_tp = &tmpl->as.class_.tparams;
  s->cur_ta = ta;
  clone = clone_subst(s, tmpl);
  clone->as.class_.name = t->name;
  clone->as.class_.tparams.count = 0;
  nodelist_push(s->arena, &sema_inst_list, clone);
  s->cur_tp = saved_tp;
  s->cur_ta = saved_ta;
  /* the body is analyzed where the template was written */
  enter_package(s, tmpl_pkg);
  {
    Type *saved_elem = s->elem_type;
    enter_package(s, saved_pkg);
    s->elem_type = type_ref(s, arg);
    enter_package(s, tmpl_pkg);
    sema_class(s, clone, 0);
    s->elem_type = saved_elem;
  }
  enter_package(s, saved_pkg);
  s->in_lib = saved_lib;
  t->info->is_interface = 0;
}

static Type* new_type(Sema *s, String pkg, String name, int declared) {
  Type *t = arena_alloc_t(s->arena, Type);
  t->kind = TYPE_CLASS;
  t->is_lib = s->in_lib;
  t->declared = declared;
  t->line = s->cur_line;
  t->name = name;
  t->pkg = pkg;
  if (pkg.size == 0) {
    /* the classes that give the built-in value types their methods and constants */
    if (string_equal_cstr(name, "String")) { t->value_of = &t_string; }
    else if (string_equal_cstr(name, "Number")) { t->value_of = &t_number; }
    else if (string_equal_cstr(name, "Boolean")) { t->value_of = &t_bool; }
    else if (string_equal_cstr(name, "Function")) { t->value_of = &t_func; }
  }
  if (pkg.size == 0 && string_equal_cstr(name, "Object")) { g_object_type = t; }
  t->info = arena_alloc_t(s->arena, ClassInfo);
  memset(t->info, 0, sizeof(ClassInfo));
  t->info->type = t;
  t->info->id = s->type_count;
  if (s->type_count == s->type_cap) {
    int cap = s->type_cap ? s->type_cap * 2 : 8;
    Type **items = arena_alloc(s->arena, sizeof(Type*) * (size_t) cap, ARENA_ALIGN);
    if (s->type_count) { memcpy(items, s->types, sizeof(Type*) * (size_t) s->type_count); }
    s->types = items;
    s->type_cap = cap;
  }
  s->types[s->type_count++] = t;
  return t;
}

/* A generic instance such as "List.<Vec2>": the argument is made canonical (qualified) in the
** current package so every spelling gives the same type. */
static Type* generic_ref(Sema *s, String name, const char *dot) {
  String base = string_from_parts(name.c_str, (size_t) (dot - name.c_str));
  const char *a = dot + 2;
  String arg = string_from_parts(a, (size_t) (name.c_str + name.size - a - 1));
  void *found = visible_lookup(s, base, cand_template, NULL);
  int k;
  Node *tmpl, *tmpl_pkg;
  String canon, instance, simple_base;
  Type *t, *argt;
  if (!found) { return new_type(s, s->cur_pkg, name, 0); }
  k = (int) (long) found - 1;
  tmpl = s->templates[k];
  tmpl_pkg = s->tmpl_pkg[k];
  argt = builtin_type(arg) ? NULL : type_ref(s, arg);
  canon = (argt && argt->kind == TYPE_CLASS) ? type_fullname(argt) : arg;
  simple_base = tmpl->as.class_.name;
  instance = string_concat(string_concat(string_concat(simple_base, GetStr(".<")), canon), GetStr(">"));
  t = find_exact(s, tmpl_pkg ? tmpl_pkg->as.package.name : GetStr(""), instance);
  if (t) { return t; }
  t = new_type(s, tmpl_pkg ? tmpl_pkg->as.package.name : GetStr(""), instance, 0);
  if (s->in_decl) {
    instantiate_generic(s, t, tmpl, tmpl_pkg, canon);
  } else {
    if (s->npending == s->cpending) {
      s->cpending = s->cpending ? s->cpending * 2 : 8;
      s->pending = realloc(s->pending, sizeof(PendingInst) * (size_t) s->cpending);
    }
    s->pending[s->npending].t = t;
    s->pending[s->npending].tmpl = tmpl;
    s->pending[s->npending].pkg = tmpl_pkg;
    s->pending[s->npending].arg = canon;
    s->npending++;
  }
  return t;
}

static Type* type_ref_impl(Sema *s, String name, int force_new) {
  Type *t;
  int k, len = (int) name.size;
  if (name.size == 0) { return &t_unknown; }
  t = builtin_type(name);
  if (t && !force_new) { return t; }
  for (k = 0; k + 1 < len; k++) {
    if (name.c_str[k] == '.' && name.c_str[k + 1] == '<') { return generic_ref(s, name, name.c_str + k); }
  }
  if (force_new) {
    t = find_exact(s, s->cur_pkg, name);
    if (t) { t->declared = 1; return t; }
    return new_type(s, s->cur_pkg, name, 1);
  }
  t = resolve_visible(s, name);
  if (t) { return t; }
  return new_type(s, s->cur_pkg, name, 0);
}

static Scope* scope_push(Sema *s, int is_var_scope) {
  Scope *sc = arena_alloc_t(s->arena, Scope);
  sc->parent = s->scope;
  sc->syms = NULL;
  sc->count = 0;
  sc->cap = 0;
  sc->is_var_scope = is_var_scope;
  sc->open_mark = s->nopen;
  return s->scope = sc;
}

static void scope_pop(Sema *s) {
  s->nopen = s->scope->open_mark;
  s->scope = s->scope->parent;
}

static int ns_split_name(String name) {
  int i;
  for (i = 0; i + 1 < (int) name.size; i++) {
    if (name.c_str[i] == ':' && name.c_str[i + 1] == ':') { return i; }
  }
  return -1;
}

/* A function, variable or constant directly in a named package is known by "pkg.name"; the others by their name. */
static String package_key(Sema *s, String name) {
  if (!s->cur_pkg.size) { return name; }
  return string_concat(string_concat(s->cur_pkg, GetStr(".")), name);
}

static Scope* var_scope(Scope *sc) {
  while (sc->parent && !sc->is_var_scope) { sc = sc->parent; }
  return sc;
}

static int at_package_level(Sema *s) {
  return s->fn_depth == 0 && !s->self && !var_scope(s->scope)->parent;
}

static Symbol* declare(Sema *s, String name, SymKind kind, Type *type, Node *decl, int flags) {
  Scope *sc = s->scope;
  Symbol *sym = arena_alloc_t(s->arena, Symbol);
  if (kind == SYM_VAR) {
    while (sc->parent && !sc->is_var_scope) { sc = sc->parent; }
  }
  if (kind != SYM_CLASS && kind != SYM_PARAM && at_package_level(s)) { name = package_key(s, name); }
  sym->name = name;
  sym->kind = kind;
  sym->type = type ? type : &t_unknown;
  sym->decl = decl;
  sym->pkgnode = s->cur_pkgnode;
  sym->flags = flags;
  if (sc->count == sc->cap) {
    int cap = sc->cap ? sc->cap * 2 : 8;
    Symbol **items = arena_alloc(s->arena, sizeof(Symbol*) * (size_t) cap, ARENA_ALIGN);
    if (sc->count) { memcpy(items, sc->syms, sizeof(Symbol*) * (size_t) sc->count); }
    sc->syms = items;
    sc->cap = cap;
  }
  sc->syms[sc->count++] = sym;
  return sym;
}

static Field* class_find_field(Type *ct, String name);
static Method* class_find_method(Type *ct, String name);
static Method* class_find_accessor(Type *ct, String name, int flag);

/* A method that is not the constructor of its class (a constructor is not a member one can name) and not an accessor (those are properties). */
static Method* find_plain_method(Type *ct, String name) {
  Method *m = class_find_method(ct, name);
  if (m && (m->flags & (MOD_GET | MOD_SET))) { return NULL; }
  return m && m->owner && string_equal(m->name, m->owner->name) ? NULL : m;
}

static Symbol* lookup_key(Sema *s, String key) {
  Scope *sc;
  int i;
  for (sc = s->scope; sc; sc = sc->parent) {
    for (i = sc->count - 1; i >= 0; i--) {
      if (string_equal(sc->syms[i]->name, key)) { return sc->syms[i]; }
    }
  }
  return NULL;
}

/* A variable or function of a package that is not public, seen from another package. */
static int sym_hidden(Sema *s, Symbol *sym) {
  return sym && !s->in_lib && sym->pkgnode && sym->kind != SYM_CLASS && !(sym->flags & MOD_PUBLIC) &&
    !string_equal(sym->pkgnode->as.package.name, s->cur_pkgnode ? s->cur_pkgnode->as.package.name : GetStr(""));
}

static String resolve_member(Sema *s, Type *ct, String name);

/* Whether the symbol belongs to the outermost scope: a definition of a package, not a local. */
static int sym_in_root_scope(Sema *s, Symbol *sym) {
  Scope *sc = s->scope;
  int i;
  while (sc->parent) { sc = sc->parent; }
  for (i = 0; i < sc->count; i++) { if (sc->syms[i] == sym) { return 1; } }
  return 0;
}

/* A plain name: locals, then the members of the class, then what the package and its imports define. */
static Symbol* lookup(Sema *s, String name) {
  Symbol *sym = lookup_key(s, name);
  Symbol *found = NULL, *global = NULL;
  int i;
  s->ambiguous = 0;
  /* a definition of the unnamed package yields to the members of the class, and from a named package to what the imports bring */
  if (sym && (!sym->pkgnode || !sym->pkgnode->as.package.name.size) && sym_in_root_scope(s, sym)) {
    global = sym;
    sym = NULL;
  }
  if (sym) { return sym; }
  if (s->self) {
    String mn = resolve_member(s, s->self, name);
    Field *mf = class_find_field(s->self, mn);
    Method *mm = mf ? NULL : find_plain_method(s->self, mn);
    if (!mf && !mm) { mm = class_find_accessor(s->self, mn, MOD_GET); }
    /* a static method does not see the instance members: what has the name outside the class is meant */
    if ((mf || mm) && global && s->in_static && !((mf ? mf->flags : mm->flags) & MOD_STATIC)) { return global; }
    if (mf || mm) { return NULL; }
  }
  if (global && !s->cur_pkg.size) { return global; }
  if (s->cur_pkg.size && (sym = lookup_key(s, package_key(s, name)))) { return sym; }
  for (i = 0; i < s->nimports; i++) {
    String imp = s->imports[i];
    sym = NULL;
    if (imp.size > 2 && imp.c_str[imp.size - 1] == '*' && imp.c_str[imp.size - 2] == '.') {
      sym = lookup_key(s, string_concat(string_from_parts(imp.c_str, imp.size - 1), name));
    } else {
      int d = qualifier_dot(imp);
      if (d >= 0 && imp.size - (size_t) d - 1 == name.size && memcmp(imp.c_str + d + 1, name.c_str, name.size) == 0) {
        sym = lookup_key(s, imp);
      }
    }
    if (sym_hidden(s, sym)) { sym = NULL; }
    if (sym && found && sym != found) { s->ambiguous = 1; }
    if (sym && !found) { found = sym; }
  }
  return found ? found : global;
}

/* Like lookup, and an identifier that names something in a package takes its full key from then on. */
static Symbol* lookup_ident(Sema *s, Node *id) {
  Symbol *sym = lookup(s, id->as.ident.name);
  if (s->ambiguous) {
    sema_error(s, id, "ambiguous reference to '%s'", id->as.ident.name.c_str);
    s->ambiguous = 0;
  }
  if (sym && !string_equal(sym->name, id->as.ident.name)) { id->as.ident.name = sym->name; }
  return sym;
}

static Symbol* local_var(Sema *s, String name) {
  Scope *sc = s->scope;
  int i;
  while (sc->parent && !sc->is_var_scope) { sc = sc->parent; }
  for (i = sc->count - 1; i >= 0; i--) {
    if (string_equal(sc->syms[i]->name, name)) { return sc->syms[i]; }
  }
  return NULL;
}

static void hoist_vars(Sema *s, Node *n) {
  int i;
  if (!n) { return; }
  switch (n->type) {
    case NODE_VAR:
      if (n->as.var.flags & MOD_CONST) { break; }
      for (i = 0; i < n->as.var.decls.count; i++) {
        Node *d = n->as.var.decls.items[i];
        Type *dt = d->as.vardecl.type.size ? type_ref(s, d->as.vardecl.type) : (d->infer ? (Type*) d->infer : &t_any);
        Symbol *old = local_var(s, d->as.vardecl.name);
        if (old && old->kind == SYM_VAR && old->type != dt && old->type->kind != TYPE_UNKNOWN && dt->kind != TYPE_UNKNOWN) {
          sema_error(s, d, "variable '%s' is already declared with the type '%s'", d->as.vardecl.name.c_str, old->type->name.c_str);
        }
        declare(s, d->as.vardecl.name, SYM_VAR, dt, d, n->as.var.flags);
      }
      break;
    case NODE_FUNCTION:
      if (n->as.function.name.size) {
        n->is_closure = 1;
        declare(s, n->as.function.name, SYM_VAR, &t_func, n, 0);
      }
      break;
    case NODE_BLOCK:
      for (i = 0; i < n->as.block.stmts.count; i++) { hoist_vars(s, n->as.block.stmts.items[i]); }
      break;
    case NODE_IF:
      hoist_vars(s, n->as.if_.then_);
      hoist_vars(s, n->as.if_.else_);
      break;
    case NODE_WHILE: hoist_vars(s, n->as.while_.body); break;
    case NODE_DO:    hoist_vars(s, n->as.do_.body); break;
    case NODE_FOR:
      hoist_vars(s, n->as.for_.init);
      hoist_vars(s, n->as.for_.body);
      break;
    case NODE_FORIN:
      hoist_vars(s, n->as.forin.decl);
      hoist_vars(s, n->as.forin.body);
      break;
    case NODE_SWITCH:
      for (i = 0; i < n->as.switch_.cases.count; i++) {
        int j;
        Node *c = n->as.switch_.cases.items[i];
        for (j = 0; j < c->as.case_.body.count; j++) { hoist_vars(s, c->as.case_.body.items[j]); }
      }
      break;
    case NODE_TRY:
      hoist_vars(s, n->as.try_.body);
      for (i = 0; i < n->as.try_.catches.count; i++) {
        hoist_vars(s, n->as.try_.catches.items[i]->as.catch_.body);
      }
      hoist_vars(s, n->as.try_.finally_);
      break;
    default:
      break;
  }
}

static int class_is_a(Type *sub, Type *target);

static int types_compat(Type *a, Type *b) {
  if (!a || !b) { return 1; }
  if (a == b) { return 1; }
  if (a->kind == TYPE_UNKNOWN || b->kind == TYPE_UNKNOWN) { return 1; }
  if (a->kind == TYPE_ANY || b->kind == TYPE_ANY) { return 1; }
  if (a->kind == TYPE_NULL || b->kind == TYPE_NULL) { return 1; }
  if (a->kind == TYPE_BOOL) { return b->kind != TYPE_VOID; }
  if (a->kind == TYPE_OBJECT || a == g_object_type) { return b->kind != TYPE_VOID; }
  if (a->kind == TYPE_CLASS && b->kind == TYPE_CLASS) {
    if (class_is_a(b, a)) { return 1; }
    return string_equal_cstr(a->name, "Function") || string_equal_cstr(b->name, "Function");
  }
  if (a->kind == TYPE_FUNCTION) {
    return b->kind == TYPE_FUNCTION || b->kind == TYPE_OBJECT || (b->kind == TYPE_CLASS && string_equal_cstr(b->name, "Function"));
  }
  if (a->kind == TYPE_CLASS) {
    if (b->kind == TYPE_FUNCTION) { return string_equal_cstr(a->name, "Function"); }
    return b->kind == TYPE_ARRAY;
  }
  if (a->kind == TYPE_INT || a->kind == TYPE_UINT || a->kind == TYPE_NUMBER) {
    return b->kind == TYPE_INT || b->kind == TYPE_UINT || b->kind == TYPE_NUMBER;
  }
  return a->kind == b->kind;
}

static Field* class_find_field(Type *ct, String name);
static Method* class_find_method(Type *ct, String name);
static Method* class_find_accessor(Type *ct, String name, int flag);

/* Whether `n` names a class (A in A.member) rather than a variable holding an instance. */
static int is_class_ref(Sema *s, Node *n) {
  Symbol *sym;
  Type *ct;
  if (n->type != NODE_IDENT) { return 0; }
  sym = lookup(s, n->as.ident.name);
  if (sym && (sym->kind == SYM_VAR || sym->kind == SYM_PARAM || sym->kind == SYM_CONST)) { return 0; }
  if (s->self && (class_find_field(s->self, n->as.ident.name) ||
      class_find_accessor(s->self, n->as.ident.name, MOD_GET) ||
      find_plain_method(s->self, n->as.ident.name))) { return 0; }
  ct = resolve_visible(s, n->as.ident.name);
  return ct && ct->kind == TYPE_CLASS && ct->declared;
}

static void check_access(Sema *s, Node *at, String name, Type *owner, int flags) {
  if (!owner) { return; }
  if ((flags & MOD_PRIVATE) && s->self != owner) {
    sema_error(s, at, "'%s' is private to class '%s'", name.c_str, owner->name.c_str);
  } else if ((flags & MOD_PROTECTED) && !(s->self && class_is_a(s->self, owner))) {
    sema_error(s, at, "'%s' is protected in class '%s'", name.c_str, owner->name.c_str);
  } else if (!(flags & (MOD_PUBLIC | MOD_PRIVATE | MOD_PROTECTED)) && ns_split_name(name) < 0 && owner->info && !owner->info->is_interface &&
             !string_equal(owner->pkg, s->cur_pkg)) {
    sema_error(s, at, "'%s' is internal to the package of class '%s'", name.c_str, owner->name.c_str);
  }
}

/* A member reached through a class name must be static, through an instance must not be. */
static void check_static_use(Sema *s, Node *at, String name, int flags, int via_class, Type *owner) {
  int is_static = (flags & MOD_STATIC) != 0;
  if (via_class && !is_static) {
    sema_error(s, at, "'%s' is an instance member and cannot be used through the class", name.c_str);
  } else if (via_class && at->type == NODE_MEMBER && owner && at->as.member.obj->stype &&
             at->as.member.obj->stype != owner && class_is_a((Type*) at->as.member.obj->stype, owner)) {
    sema_error(s, at, "'%s' is a static member of '%s' and is not inherited by '%s'", name.c_str, owner->name.c_str,
      ((Type*) at->as.member.obj->stype)->name.c_str);
  } else if (!via_class && is_static && at->type == NODE_MEMBER && owner) {
    /* a static member reached through an instance is the one of its class */
    Node *cls = node_new(s->arena, NODE_IDENT, at->line);
    cls->as.ident.name = type_fullname(owner);
    cls->stype = owner;
    at->as.member.obj = cls;
  }
}

static Type* value_class(Sema *s, Type *t);
static Type* param_type_of(Sema *s, Node *fn, int i);

/* Rejects writes to constants, read-only properties and methods. */
static void check_assignable(Sema *s, Node *t) {
  if (t->type == NODE_IDENT) {
    Symbol *sym = lookup_ident(s, t);
    Field *cf = s->self && sym ? class_find_field(s->self, t->as.ident.name) : NULL;
    if (cf && sym->decl == cf->decl) {
      /* a field: a constant one is written by the constructor of its class */
      if ((cf->flags & MOD_CONST) && ((cf->flags & MOD_STATIC) || !s->in_ctor || cf->owner != s->self)) {
        sema_error(s, t, "cannot assign to the constant '%s'", t->as.ident.name.c_str);
      }
      return;
    }
    if (sym && sym->kind == SYM_CONST && sym->decl && sym->decl->type == NODE_VARDECL && sym->decl->as.vardecl.init) {
      sema_error(s, t, "cannot assign to the constant '%s'", t->as.ident.name.c_str);
      return;
    }
    if (sym && sym->kind == SYM_FUNC && sym->decl && sym->decl->type == NODE_FUNCTION &&
        !(sym->decl->as.function.flags & (MOD_GET | MOD_SET)) &&
        !(s->self && (class_find_field(s->self, t->as.ident.name) || class_find_accessor(s->self, t->as.ident.name, MOD_SET)))) {
      sema_error(s, t, "cannot assign to the function '%s'", t->as.ident.name.c_str);
      return;
    }
    if (!sym && s->self) {
      Field *f = class_find_field(s->self, t->as.ident.name);
      if (f) {
        if ((f->flags & MOD_CONST) && ((f->flags & MOD_STATIC) || !s->in_ctor || f->owner != s->self)) {
          sema_error(s, t, "cannot assign to the constant '%s'", t->as.ident.name.c_str);
        }
        return;
      }
      if (class_find_accessor(s->self, t->as.ident.name, MOD_SET)) { return; }
      if (class_find_accessor(s->self, t->as.ident.name, MOD_GET)) {
        sema_error(s, t, "the property '%s' is read-only", t->as.ident.name.c_str);
      } else if (class_find_method(s->self, t->as.ident.name)) {
        sema_error(s, t, "cannot assign to the method '%s'", t->as.ident.name.c_str);
      }
    }
  } else if (t->type == NODE_MEMBER) {
    Type *o = (Type*) t->as.member.obj->stype;
    Type *look;
    Field *f;
    if (!o || o->kind == TYPE_ANY || o->kind == TYPE_UNKNOWN) { return; }
    look = value_class(s, o);
    if (!look) { look = o; }
    f = class_find_field(o, t->as.member.name);
    if (f) {
      int self_ref = t->as.member.obj->type == NODE_THIS;
      if ((f->flags & MOD_CONST) && ((f->flags & MOD_STATIC) || !s->in_ctor || !self_ref || f->owner != s->self)) {
        sema_error(s, t, "cannot assign to the constant '%s'", t->as.member.name.c_str);
      }
      return;
    }
    if (class_find_accessor(look, t->as.member.name, MOD_SET)) { return; }
    if (class_find_accessor(look, t->as.member.name, MOD_GET)) {
      sema_error(s, t, "the property '%s' is read-only", t->as.member.name.c_str);
    } else if (class_find_method(look, t->as.member.name) && !(o->kind == TYPE_CLASS && o->info && o->info->dynamic)) {
      sema_error(s, t, "cannot assign to the method '%s'", t->as.member.name.c_str);
    }
  }
}

/* The constructor a class declares itself (its method named like the class, without the generic arguments). */
static Method* find_constructor(Type *t) {
  ClassInfo *ci = t ? t->info : NULL;
  const char *dot;
  size_t len;
  int i;
  if (!ci) { return NULL; }
  dot = strstr(t->name.c_str, ".<");
  len = dot ? (size_t) (dot - t->name.c_str) : t->name.size;
  for (i = 0; i < ci->method_count; i++) {
    Method *m = &ci->methods[i];
    if (m->name.size == len && memcmp(m->name.c_str, t->name.c_str, len) == 0 && !(m->flags & (MOD_GET | MOD_SET | MOD_STATIC))) { return m; }
  }
  return NULL;
}

/* push(...args) and friends: when the class has a one-parameter __push, every argument must fit it. */
static void check_rest_siblings(Sema *s, Node *call, Type *cls, Method *m) {
  NodeList *ps;
  Method *fast;
  String name;
  int i;
  if (!m->decl || m->decl->type != NODE_FUNCTION) { return; }
  ps = &m->decl->as.function.params;
  if (!ps->count || !ps->items[ps->count - 1]->as.param.rest || ps->count != 1) { return; }
  name = string_concat(GetStr("__"), m->name);
  fast = class_find_method(cls, name);
  if (!fast || !fast->decl || fast->decl->as.function.params.count != 1) { return; }
  for (i = 0; i < call->as.call.args.count; i++) {
    Type *want = (Type*) fast->decl->as.function.params.items[0]->stype;
    Type *got = (Type*) call->as.call.args.items[i]->stype;
    if (!want) {
      String tn = fast->decl->as.function.params.items[0]->as.param.type;
      Type *known = tn.size ? builtin_type(tn) : NULL;
      want = known;
    }
    if (want && got && !types_compat(want, got)) {
      sema_error(s, call->as.call.args.items[i], "argument %d: expected '%s', got '%s'", i + 1, want->name.c_str, got->name.c_str);
    }
  }
}

static void validate_call(Sema *s, Node *at, NodeList *args, Node *decl) {
  NodeList *params;
  int required = 0;
  int nfixed;
  int i;
  if (!decl || decl->type != NODE_FUNCTION) { return; }
  params = &decl->as.function.params;
  nfixed = params->count;
  if (nfixed && params->items[nfixed - 1]->as.param.rest) { nfixed--; }
  for (i = 0; i < nfixed; i++) {
    if (!params->items[i]->as.param.value) { required++; }
  }
  if (args->count < required) {
    sema_error(s, at, "too few arguments: expected at least %d, got %d",
      required, args->count);
  }
  if (args->count > nfixed && nfixed == params->count) {
    sema_error(s, at, "too many arguments: expected %d, got %d",
      params->count, args->count);
  }
  for (i = 0; i < args->count && i < nfixed; i++) {
    Type *got = (Type*) args->items[i]->stype;
    Type *want = (Type*) params->items[i]->stype;
    if (!types_compat(want, got)) {
      sema_error(s, args->items[i], "argument %d: expected '%s', got '%s'",
        i + 1, want->name.c_str, got->name.c_str);
    }
  }
}

static int is_compare(TokenType op) {
  switch (op) {
    case TOK_EQ: case TOK_NE: case TOK_SEQ: case TOK_SNE:
    case TOK_LT: case TOK_GT: case TOK_LE: case TOK_GE:
    case TOK_INSTANCEOF: case TOK_IN: case TOK_IS:
      return 1;
    default:
      return 0;
  }
}

static String name_of(const char *p) {
  return string_from_parts(p, strlen(p));
}

static void declare_builtins(Sema *s) {
  declare(s, name_of("NaN"), SYM_CONST, &t_number, NULL, 0);
  declare(s, name_of("Infinity"), SYM_CONST, &t_number, NULL, 0);
  declare(s, name_of("undefined"), SYM_CONST, &t_any, NULL, 0);
  declare(s, name_of("arguments"), SYM_VAR, &t_array, NULL, 0);
}

static int cb_has_value_return(Node *n, void *ud) {
  if (n->type == NODE_FUNCTION) { return 1; }
  if (n->type == NODE_RETURN && n->as.ret.value) { *(int*) ud = 1; }
  if (n->type == NODE_THROW) { *(int*) ud = 1; }
  return 0;
}

typedef struct DefaultCheck {
  Node *fn;
  int bad;
} DefaultCheck;

static int cb_default_const(Node *n, void *ud) {
  DefaultCheck *dc = ud;
  int i;
  switch (n->type) {
    case NODE_CALL: case NODE_NEW: case NODE_FUNCTION: case NODE_ASSIGN: case NODE_UPDATE: case NODE_ARRAY: case NODE_OBJECT:
      dc->bad = 1;
      return 1;
    case NODE_IDENT:
      for (i = 0; i < dc->fn->as.function.params.count; i++) {
        if (string_equal(dc->fn->as.function.params.items[i]->as.param.name, n->as.ident.name)) { dc->bad = 1; }
      }
      return 0;
    default:
      return 0;
  }
}

/* Types for the untyped locals of a function. A variable declared with `var x = value` and no type is untyped (*) in AS3; when everything
** that is ever assigned to it has one and the same type (numbers, a class, text) the code can keep it in that type instead of in a box,
** which is much faster and cannot be told apart. The function is analyzed once to see what is assigned, then again with the answer. */
typedef struct InferEntry {
  Node *decl;
  Type *type;
  int null_seen;
  int blocked;
} InferEntry;

typedef struct InferSet {
  InferEntry *items;
  int count;
  int cap;
} InferSet;

static InferEntry* infer_entry(InferSet *set, Node *decl) {
  int i;
  for (i = 0; i < set->count; i++) { if (set->items[i].decl == decl) { return &set->items[i]; } }
  if (set->count == set->cap) {
    set->cap = set->cap ? set->cap * 2 : 16;
    set->items = realloc(set->items, sizeof(InferEntry) * (size_t) set->cap);
  }
  memset(&set->items[set->count], 0, sizeof(InferEntry));
  set->items[set->count].decl = decl;
  return &set->items[set->count++];
}

/* A value of this type is assigned to the variable of `decl`. */
static void infer_add(Sema *s, Node *decl, Type *t) {
  InferEntry *e;
  if (!s->collect || !decl) { return; }
  e = infer_entry(s->collect, decl);
  if (e->blocked) { return; }
  if (!t) { e->blocked = 1; return; }
  switch (t->kind) {
    case TYPE_NULL: e->null_seen = 1; return;
    case TYPE_INT: case TYPE_UINT: case TYPE_NUMBER: t = &t_number; break;
    case TYPE_BOOL: case TYPE_STRING: break;
    case TYPE_CLASS: case TYPE_OBJECT: case TYPE_ARRAY: case TYPE_FUNCTION:
      /* a class of the program stays untyped: what AS3 finds out when it runs (a private member, a missing method) is then not an error here */
      if (t->kind == TYPE_CLASS && (!t->info || t->info->is_interface || !t->is_lib)) { e->blocked = 1; return; }
      break;
    default: e->blocked = 1; return;
  }
  if (!e->type) { e->type = t; return; }
  if (e->type == t) { return; }
  if (e->type->kind == TYPE_CLASS && t->kind == TYPE_CLASS) {
    if (class_is_a(t, e->type)) { return; }
    if (class_is_a(e->type, t)) { e->type = t; return; }
  }
  e->blocked = 1;
}

/* The local variable an identifier names, when it was declared without a type (and is not a variable of a package). */
static Node* infer_decl_of(Sema *s, Node *target) {
  Symbol *sym;
  if (!s->collect || target->type != NODE_IDENT || s->fn_depth == 0) { return NULL; }
  sym = lookup(s, target->as.ident.name);
  if (!sym || (sym->kind != SYM_VAR && sym->kind != SYM_CONST) || !sym->decl || sym->decl->type != NODE_VARDECL) { return NULL; }
  if (sym->decl->as.vardecl.type.size || sym_in_root_scope(s, sym)) { return NULL; }
  return sym->decl;
}

static int cb_untyped_local(Node *n, void *ud) {
  if (n->type == NODE_VARDECL && !n->as.vardecl.type.size && n->as.vardecl.init) { *(int*) ud = 1; }
  return 0;
}

static void sema_function_run(Sema *s, Node *n);

static void sema_function(Sema *s, Node *n) {
  int untyped = 0;
  if (!s->in_lib && !s->collect && n->as.function.body) { ast_walk(n->as.function.body, cb_untyped_local, &untyped); }
  if (untyped) {
    /* The types are found by trying them: first each variable is given the type of its initial value, then the function is analyzed
    ** again and a variable that gets something else assigned goes back to being untyped, until nothing changes. */
    InferSet set;
    int i, round, changed;
    memset(&set, 0, sizeof set);
    for (round = 0; round < 6; round++) {
      set.count = 0;
      s->collect = &set;
      s->collect_init_only = round == 0;
      s->quiet++;
      sema_function_run(s, n);
      s->quiet--;
      s->collect = NULL;
      changed = 0;
      for (i = 0; i < set.count; i++) {
        InferEntry *e = &set.items[i];
        Type *want = (!e->blocked && e->type && !(e->null_seen && (e->type->kind == TYPE_NUMBER || e->type->kind == TYPE_BOOL))) ? e->type : NULL;
        if (e->decl->infer_off) { want = NULL; }
        if (round > 0 && !want) { e->decl->infer_off = 1; }
        if (want != (Type*) e->decl->infer) { e->decl->infer = want; changed = 1; }
      }
      if (round > 0 && !changed) { break; }
    }
    s->collect_init_only = 0;
    free(set.items);
  }
  sema_function_run(s, n);
}

static void sema_function_run(Sema *s, Node *n) {
  Type *ret = type_ref(s, n->as.function.rettype);
  Type *saved_ret = s->ret;
  int saved_static = s->in_static;
  int saved_ctor = s->in_ctor;
  int i;
  int seen_default = 0;
  n->stype = ret;
  n->rtype = ret;
  if (!n->is_closure) {
    s->in_static = (n->as.function.flags & MOD_STATIC) != 0;
    s->in_ctor = s->self && !(n->as.function.flags & (MOD_STATIC | MOD_GET | MOD_SET)) && string_equal(n->as.function.name, s->self->name);
  } else {
    s->in_ctor = 0;
  }
  scope_push(s, 1);
  hoist_vars(s, n->as.function.body);
  for (i = 0; i < n->as.function.params.count; i++) {
    Node *p = n->as.function.params.items[i];
    int j;
    for (j = 0; j < i; j++) {
      if (string_equal(n->as.function.params.items[j]->as.param.name, p->as.param.name)) {
        sema_error(s, p, "duplicate parameter '%s'", p->as.param.name.c_str);
      }
    }
    Type *pt = p->as.param.rest ? type_ref(s, GetStr("Array")) : type_ref(s, p->as.param.type);
    p->stype = pt;
    if (p->as.param.value) {
      Type *vt;
      DefaultCheck dc;
      dc.fn = n;
      dc.bad = 0;
      ast_walk(p->as.param.value, cb_default_const, &dc);
      if (dc.bad) { sema_error(s, p, "the default value of '%s' must be a constant", p->as.param.name.c_str); }
      vt = sema_expr(s, p->as.param.value);
      seen_default = 1;
      if (p->as.param.type.size && !types_compat(pt, vt)) {
        sema_error(s, p, "the default value of '%s' is a '%s', not a '%s'", p->as.param.name.c_str, vt->name.c_str, pt->name.c_str);
      }
    } else if (seen_default && !p->as.param.rest) {
      sema_error(s, p, "required parameter '%s' follows an optional one", p->as.param.name.c_str);
    }
    declare(s, p->as.param.name, SYM_PARAM, pt, p, 0);
  }
  s->ret = ret;
  s->fn_depth++;
  sema_stmt(s, n->as.function.body);
  s->fn_depth--;
  if (n->as.function.body && !s->in_ctor && ret && ret->kind != TYPE_VOID && ret->kind != TYPE_UNKNOWN &&
      ret->kind != TYPE_ANY && !(n->as.function.flags & MOD_NATIVE)) {
    int returns = 0;
    ast_walk(n->as.function.body, cb_has_value_return, &returns);
    if (!returns) { sema_error(s, n, "function '%s' does not return a value", n->as.function.name.size ? n->as.function.name.c_str : "(anonymous)"); }
  }
  s->ret = saved_ret;
  s->in_static = saved_static;
  s->in_ctor = saved_ctor;
  scope_pop(s);
}

static void sema_var(Sema *s, Node *n) {
  int i;
  if (s->fn_depth > 0 && (n->as.var.flags & (MOD_PUBLIC | MOD_PRIVATE | MOD_PROTECTED | MOD_INTERNAL | MOD_STATIC | MOD_FINAL | MOD_OVERRIDE))) {
    sema_error(s, n, "a variable declared inside a function cannot have modifiers");
  }
  for (i = 0; i < n->as.var.decls.count; i++) {
    Node *d = n->as.var.decls.items[i];
    Type *t = type_ref(s, d->as.vardecl.type);
    Type *init = NULL;
    if (d->as.vardecl.init) {
      init = sema_expr(s, d->as.vardecl.init);
      if (d->as.vardecl.type.size && !types_compat(t, init)) {
        sema_error(s, d, "cannot assign '%s' to '%s'",
          init->name.c_str, t->name.c_str);
      }
    }
    if (!d->as.vardecl.type.size) {
      t = d->infer ? (Type*) d->infer : &t_any;
      if (s->collect && s->fn_depth > 0) {
        if (d->as.vardecl.init) { infer_add(s, d, init); } else { infer_add(s, d, NULL); }
      }
    }
    if (!d->as.vardecl.type.size && s->self && s->fn_depth == 0) {
      Field *cf = class_find_field(s->self, d->as.vardecl.name);
      if (cf) { t = cf->type; }
    }
    d->stype = t;
    {
      Symbol *sym = local_var(s, at_package_level(s) ? package_key(s, d->as.vardecl.name) : d->as.vardecl.name);
      if (sym && (n->as.var.flags & MOD_CONST) ? (sym->kind == SYM_CONST && sym->decl == d) : sym && sym->kind == SYM_VAR) {
        sym->type = t;
        sym->decl = d;
        continue;
      }
    }
    declare(s, d->as.vardecl.name,
      (n->as.var.flags & MOD_CONST) ? SYM_CONST : SYM_VAR, t, d, n->as.var.flags);
  }
}

static int type_size(Type *t) {
  if (!t) { return 4; }
  if (t->kind == TYPE_NUMBER) { return 8; }
  return 4;
}

static Field* class_find_field(Type *ct, String name) {
  ClassInfo *ci = ct ? ct->info : NULL;
  int i;
  if (!ci) { return NULL; }
  for (i = 0; i < ci->field_count; i++) {
    if (string_equal(ci->fields[i].name, name)) { return &ci->fields[i]; }
  }
  if (ci->super) { return class_find_field(ci->super, name); }
  return NULL;
}

static Method* class_find_method(Type *ct, String name) {
  ClassInfo *ci = ct ? ct->info : NULL;
  int i;
  if (!ci) { return NULL; }
  for (i = 0; i < ci->method_count; i++) {
    if (string_equal(ci->methods[i].name, name)) { return &ci->methods[i]; }
  }
  if (ci->super) { return class_find_method(ci->super, name); }
  if (ci->is_interface) {
    int k;
    for (k = 0; k < ci->iface_count; k++) {
      Method *m = ci->ifaces[k] != ct ? class_find_method(ci->ifaces[k], name) : NULL;
      if (m && m->owner != g_object_type) { return m; }
    }
  }
  if (ci->is_interface && g_object_type && ct != g_object_type) { return class_find_method(g_object_type, name); }
  return NULL;
}

static int class_is_a(Type *sub, Type *target) {
  int i;
  if (sub == target) { return 1; }
  if (!sub || !sub->info) { return 0; }
  if (sub->info->super && class_is_a(sub->info->super, target)) { return 1; }
  for (i = 0; i < sub->info->iface_count; i++) {
    if (class_is_a(sub->info->ifaces[i], target)) { return 1; }
  }
  return 0;
}

static Method* class_find_accessor(Type *ct, String name, int flag) {
  ClassInfo *ci = ct ? ct->info : NULL;
  int i;
  if (!ci) { return NULL; }
  for (i = 0; i < ci->method_count; i++) {
    if ((ci->methods[i].flags & flag) && string_equal(ci->methods[i].name, name)) {
      return &ci->methods[i];
    }
  }
  if (ci->super) { return class_find_accessor(ci->super, name, flag); }
  return NULL;
}

/* Namespaces: a name in a namespace is one name with "::" in it ("Football::play"); the namespaces that exist are collected before the analysis
** and the ones a `use namespace` opened are kept while its scope lasts. */
static int ns_split(String name) {
  int i;
  for (i = 0; i + 1 < (int) name.size; i++) {
    if (name.c_str[i] == ':' && name.c_str[i + 1] == ':') { return i; }
  }
  return -1;
}

static int ns_declared(Sema *s, String name) {
  int i;
  for (i = 0; i < s->nns; i++) { if (string_equal(s->ns_names[i], name)) { return 1; } }
  return 0;
}

static void ns_add(Sema *s, String name) {
  if (s->nns == s->cns) {
    int cap = s->cns ? s->cns * 2 : 8;
    String *items = arena_alloc(s->arena, sizeof(String) * (size_t) cap, ARENA_ALIGN);
    if (s->nns) { memcpy(items, s->ns_names, sizeof(String) * (size_t) s->nns); }
    s->ns_names = items;
    s->cns = cap;
  }
  s->ns_names[s->nns++] = name;
}

static void ns_open(Sema *s, String name) {
  if (s->nopen == s->copen) {
    int cap = s->copen ? s->copen * 2 : 8;
    String *items = arena_alloc(s->arena, sizeof(String) * (size_t) cap, ARENA_ALIGN);
    if (s->nopen) { memcpy(items, s->open_ns, sizeof(String) * (size_t) s->nopen); }
    s->open_ns = items;
    s->copen = cap;
  }
  s->open_ns[s->nopen++] = name;
}

static int has_member(Type *ct, String name) {
  return class_find_field(ct, name) || class_find_method(ct, name) ||
    class_find_accessor(ct, name, MOD_GET) || class_find_accessor(ct, name, MOD_SET);
}

/* The member name that `name` stands for in the class: a qualified name that is not a member itself is reached through its interface
** or namespace as the plain name; a plain name that is not a member may be one in a namespace that is open. */
static String resolve_member(Sema *s, Type *ct, String name) {
  int d = ns_split(name);
  int i;
  if (!ct || !ct->info) { return name; }
  if (d >= 0) {
    if (has_member(ct, name)) { return name; }
    return string_from_parts(name.c_str + d + 2, name.size - (size_t) d - 2);
  }
  if (has_member(ct, name)) { return name; }
  for (i = s->nopen - 1; i >= 0; i--) {
    String q = string_concat(string_concat(s->open_ns[i], GetStr("::")), name);
    if (has_member(ct, q)) { return q; }
  }
  {
    /* inside a class, the names a method has through the interfaces it implements are open */
    Type *c;
    for (c = ct; c && c->info; c = c->info->super) {
      int k;
      for (k = 0; k < c->info->iface_count; k++) {
        String q = string_concat(string_concat(c->info->ifaces[k]->name, GetStr("::")), name);
        if (has_member(ct, q)) { return q; }
      }
    }
  }
  return name;
}

/* Whether some class of the program has a member of this name. */
static int any_class_has(Sema *s, String name) {
  int i;
  for (i = 0; i < s->type_count; i++) {
    Type *t = s->types[i];
    if (t->kind == TYPE_CLASS && t->declared && t->info && has_member(t, name)) { return 1; }
  }
  return 0;
}

static int member_visibility(int flags);

/* A property of an untyped value that is internal to the package of the class that declares it: a use from another package
** is written with a leading '!' so that the run-time lookup only finds public members. */
static String guard_internal(Sema *s, String name) {
  int i, internal = 0, same = 0;
  String cur = s->cur_pkgnode ? s->cur_pkgnode->as.package.name : GetStr("");
  if (s->in_lib || ns_split(name) >= 0 || !name.size || strchr(name.c_str, ',')) { return name; }
  for (i = 0; i < s->type_count; i++) {
    Type *t = s->types[i];
    Field *f;
    if (t->kind != TYPE_CLASS || !t->declared || !t->info) { continue; }
    if (find_plain_method(t, name) && find_plain_method(t, name)->owner != g_object_type) { return name; }
    f = class_find_field(t, name);
    if (f && f->owner == t && member_visibility(f->flags) == MOD_INTERNAL) {
      internal = 1;
      if (string_equal(t->pkg, cur)) { same = 1; }
    }
    {
      Method *g = class_find_accessor(t, name, MOD_GET);
      Method *st = class_find_accessor(t, name, MOD_SET);
      Method *a = g ? g : st;
      if (a && a->owner == t && member_visibility(a->flags) == MOD_INTERNAL) {
        internal = 1;
        if (string_equal(t->pkg, cur)) { same = 1; }
      }
    }
  }
  if (!internal || same) { return name; }
  return string_concat(GetStr("!"), name);
}

/* The names that an access on an untyped value may stand for several of: the code generator makes them reachable by name at run time. */
static String sema_multi[256];
static int sema_nmulti;

static void note_multi(String list) {
  size_t from = 0, k;
  for (k = 0; k <= list.size; k++) {
    if (k == list.size || list.c_str[k] == ',') {
      String one = string_from_parts(list.c_str + from, k - from);
      int i, have = 0;
      for (i = 0; i < sema_nmulti; i++) { if (string_equal(sema_multi[i], one)) { have = 1; } }
      if (!have && sema_nmulti < 256) { sema_multi[sema_nmulti++] = one; }
      from = k + 1;
    }
  }
}

/* On an untyped value a plain name stands for the member of any open namespace as well as the plain one: when more than one of
** them exists in the program the names are listed, separated by commas, and the run-time lookup takes the first the object has. */
static String resolve_untyped_member(Sema *s, String name) {
  String out = GetStr("");
  int i, count = 0;
  if (ns_split(name) >= 0 || !s->nopen) { return name; }
  if (any_class_has(s, name)) { out = name; count = 1; }
  for (i = s->nopen - 1; i >= 0; i--) {
    String q = string_concat(string_concat(s->open_ns[i], GetStr("::")), name);
    if (any_class_has(s, q)) {
      out = count ? string_concat(string_concat(out, GetStr(",")), q) : q;
      count++;
    }
  }
  if (count > 1) { note_multi(out); }
  return count ? out : name;
}

static void check_qualifier(Sema *s, Node *at, String name) {
  int d = strchr(name.c_str, ',') ? -1 : ns_split(name);
  String q;
  Type *t;
  if (d < 0) { return; }
  q = string_from_parts(name.c_str, (size_t) d);
  if (ns_declared(s, q)) { return; }
  t = resolve_visible(s, q);
  if (t && t->kind == TYPE_CLASS && t->declared) { return; }
  sema_error(s, at, "undefined namespace '%s'", q.c_str);
}

static int cb_collect_ns(Node *n, void *ud) {
  if (n->type == NODE_NAMESPACE) { ns_add((Sema*) ud, n->as.import.name); }
  return 0;
}

static Method* class_find_method_slot(Type *ct, int slot) {
  ClassInfo *ci = ct ? ct->info : NULL;
  int i;
  if (!ci) { return NULL; }
  for (i = 0; i < ci->method_count; i++) {
    if (ci->methods[i].slot == slot) { return &ci->methods[i]; }
  }
  if (ci->super) { return class_find_method_slot(ci->super, slot); }
  return NULL;
}

static Field* class_add_field(Sema *s, ClassInfo *ci, String name, Type *t, int flags) {
  Field *f;
  if (ci->field_count == ci->field_cap) {
    int cap = ci->field_cap ? ci->field_cap * 2 : 4;
    Field *items = arena_alloc(s->arena, sizeof(Field) * (size_t) cap, ARENA_ALIGN);
    if (ci->field_count) { memcpy(items, ci->fields, sizeof(Field) * (size_t) ci->field_count); }
    ci->fields = items;
    ci->field_cap = cap;
  }
  f = &ci->fields[ci->field_count++];
  f->name = name;
  f->type = t;
  f->flags = flags;
  f->global_index = -1;
  f->has_const = 0;
  f->const_value = 0;
  f->init = NULL;
  f->decl = NULL;
  f->owner = ci->type;
  if (flags & MOD_STATIC) { f->offset = -1; return f; }
  f->offset = ci->size;
  ci->size += type_size(t) > 4 ? 8 : 4;
  return f;
}

static int slot_of(Sema *s, String name) {
  int i;
  for (i = 0; i < s->nslots; i++) {
    if (string_equal(s->slots[i], name)) { return i; }
  }
  if (s->nslots == s->cslots) {
    int cap = s->cslots ? s->cslots * 2 : 8;
    String *items = arena_alloc(s->arena, sizeof(String) * (size_t) cap, ARENA_ALIGN);
    if (s->nslots) { memcpy(items, s->slots, sizeof(String) * (size_t) s->nslots); }
    s->slots = items;
    s->cslots = cap;
  }
  s->slots[s->nslots] = name;
  return s->nslots++;
}

static Method* class_add_method(Sema *s, ClassInfo *ci, String name, Type *t, Node *decl, int flags) {
  Method *m;
  if (ci->method_count == ci->method_cap) {
    int cap = ci->method_cap ? ci->method_cap * 2 : 4;
    Method *items = arena_alloc(s->arena, sizeof(Method) * (size_t) cap, ARENA_ALIGN);
    if (ci->method_count) { memcpy(items, ci->methods, sizeof(Method) * (size_t) ci->method_count); }
    ci->methods = items;
    ci->method_cap = cap;
  }
  m = &ci->methods[ci->method_count++];
  m->name = name;
  m->type = t;
  m->decl = decl;
  m->flags = flags;
  if (flags & MOD_STATIC) { m->slot = -1; }
  else if (flags & (MOD_GET | MOD_SET)) {
    /* a getter and a setter of the same name need distinct vtable slots */
    String slot_name = string_concat(string_from_cstr((flags & MOD_GET) ? "get " : "set "), name);
    m->slot = slot_of(s, slot_name);
  } else { m->slot = slot_of(s, name); }
  m->func_index = -1;
  m->owner = ci->type;
  return m;
}

static void sema_class(Sema *s, Node *n, int is_interface) {
  Type *ct;
  if (!is_interface && n->as.class_.tparams.count > 0) { return; }
  ct = type_decl(s, is_interface ? n->as.interface_.name : n->as.class_.name);
  Type *saved_self = s->self;
  ClassInfo *ci = ct->info;
  NodeList *list = is_interface ? &n->as.interface_.extends : &n->as.class_.interfaces;
  Node *body = is_interface ? n->as.interface_.body : n->as.class_.body;
  int i;
  n->stype = ct;
  ci->is_interface = is_interface;
  declare(s, is_interface ? n->as.interface_.name : n->as.class_.name, SYM_CLASS, ct, n,
    is_interface ? n->as.interface_.flags : n->as.class_.flags);
  if (!is_interface) { ci->dynamic = (n->as.class_.flags & MOD_DYNAMIC) != 0; }
  set_superclass(s, ct, n, is_interface);
  for (i = 0; i < list->count; i++) {
    Type *it = type_ref(s, list->items[i]->as.ident.name);
    if (ci->iface_count == ci->iface_cap) {
      int cap = ci->iface_cap ? ci->iface_cap * 2 : 4;
      Type **items = arena_alloc(s->arena, sizeof(Type*) * (size_t) cap, ARENA_ALIGN);
      if (ci->iface_count) { memcpy(items, ci->ifaces, sizeof(Type*) * (size_t) ci->iface_count); }
      ci->ifaces = items;
      ci->iface_cap = cap;
    }
    ci->ifaces[ci->iface_count++] = it;
  }
  if (body && body->type == NODE_BLOCK && !ci->field_count && !ci->method_count) {
    for (i = 0; i < body->as.block.stmts.count; i++) {
      Node *m = body->as.block.stmts.items[i];
      if (m->type == NODE_VAR) {
        int j;
        for (j = 0; j < m->as.var.decls.count; j++) {
          Node *d = m->as.var.decls.items[j];
          Type *ft = d->as.vardecl.type.size ? type_ref(s, d->as.vardecl.type) : &t_any;
          Field *fld;
          d->stype = ft;
          fld = class_add_field(s, ci, d->as.vardecl.name, ft, m->as.var.flags);
          fld->init = d->as.vardecl.init;
            fld->decl = d;
          if ((m->as.var.flags & MOD_CONST) && (m->as.var.flags & MOD_STATIC) && d->as.vardecl.init && ft->kind != TYPE_ANY) {
            Node *iv = d->as.vardecl.init;
            if (iv->type == NODE_NUMBER) { fld->has_const = 1; fld->const_value = iv->as.number.value; }
            else if (iv->type == NODE_BOOL) { fld->has_const = 1; fld->const_value = iv->as.bool_.value ? 1 : 0; }
          }
        }
      } else if (m->type == NODE_FUNCTION && m->as.function.name.size) {
        class_add_method(s, ci, m->as.function.name,
          type_ref(s, m->as.function.rettype), m, m->as.function.flags);
      }
    }
  }
  scope_push(s, 1);
  s->self = ct;
  for (i = 0; i < ci->field_count; i++) {
    declare(s, ci->fields[i].name, SYM_VAR, ci->fields[i].type,
      n->as.class_.body, ci->fields[i].flags);
  }
  if (body && body->type == NODE_BLOCK) {
    int k;
    for (k = 0; k < body->as.block.stmts.count; k++) {
      Node *m = body->as.block.stmts.items[k];
      if (m->type == NODE_FUNCTION && m->as.function.name.size) {
        declare(s, m->as.function.name, SYM_FUNC,
          type_ref(s, m->as.function.rettype), m, m->as.function.flags);
      }
    }
    /* a namespace opened in the class body is open for all of it, wherever it is written */
    for (k = 0; k < body->as.block.stmts.count; k++) {
      if (body->as.block.stmts.items[k]->type == NODE_USENS) { sema_decl(s, body->as.block.stmts.items[k]); }
    }
    for (i = 0; i < body->as.block.stmts.count; i++) {
      sema_decl(s, body->as.block.stmts.items[i]);
    }
  }
  s->self = saved_self;
  scope_pop(s);
}

static void sema_decl(Sema *s, Node *n) {
  int i;
  if (!n) { return; }
  s->cur_line = n->line;
  switch (n->type) {
    case NODE_PACKAGE:
      enter_package(s, n);
      if (n->as.package.body && n->as.package.body->type == NODE_BLOCK) {
        for (i = 0; i < n->as.package.body->as.block.stmts.count; i++) {
          Node *st = n->as.package.body->as.block.stmts.items[i];
          if (!s->in_lib && st->type != NODE_IMPORT && st->type != NODE_CLASS && st->type != NODE_INTERFACE &&
              st->type != NODE_FUNCTION && st->type != NODE_VAR && st->type != NODE_NAMESPACE && st->type != NODE_USENS &&
              !(st->type == NODE_BLOCK && !st->as.block.stmts.count)) {
            sema_error(s, st, "only definitions can appear directly in a package");
          }
          if (!s->in_lib) {
            int j;
            String nm = st->type == NODE_CLASS ? st->as.class_.name : st->type == NODE_INTERFACE ? st->as.interface_.name :
              st->type == NODE_FUNCTION ? st->as.function.name : GetStr("");
            if (st->type == NODE_VAR && st->as.var.decls.count) { nm = st->as.var.decls.items[0]->as.vardecl.name; }
            for (j = 0; j < i && nm.size; j++) {
              Node *o = n->as.package.body->as.block.stmts.items[j];
              String on = o->type == NODE_CLASS ? o->as.class_.name : o->type == NODE_INTERFACE ? o->as.interface_.name :
                o->type == NODE_FUNCTION ? o->as.function.name : GetStr("");
              if (o->type == NODE_VAR && o->as.var.decls.count) { on = o->as.var.decls.items[0]->as.vardecl.name; }
              if (on.size && string_equal(on, nm)) { sema_error(s, st, "duplicate definition of '%s' in the package", nm.c_str); break; }
            }
          }
          if (!s->in_lib && ((st->type == NODE_FUNCTION && (st->as.function.flags & (MOD_PRIVATE | MOD_PROTECTED))) ||
              (st->type == NODE_VAR && (st->as.var.flags & (MOD_PRIVATE | MOD_PROTECTED))))) {
            sema_error(s, st, "a definition directly in a package must be public or internal");
          }
          sema_decl(s, st);
        }
      }
      break;
    case NODE_IMPORT:
      if (!s->in_lib) {
        String name = n->as.import.name;
        int dot = -1, k;
        for (k = 0; k < (int) name.size; k++) { if (name.c_str[k] == '.') { dot = k; } }
        if (dot > 0 && !(name.c_str[name.size - 1] == '*')) {
          String pkg = string_from_parts(name.c_str, (size_t) dot);
          String cls = string_from_parts(name.c_str + dot + 1, name.size - (size_t) dot - 1);
          Type *it = find_exact(s, pkg, cls);
          int tmpl = 0, ti;
          for (ti = 0; ti < s->ntemplates; ti++) {
            Node *pk = s->tmpl_pkg[ti];
            if (string_equal(s->templates[ti]->as.class_.name, cls) &&
                (pk ? string_equal(pk->as.package.name, pkg) : pkg.size == 0)) { tmpl = 1; }
          }
          int def = 0, di;
          for (di = 0; di < s->npkg_defs; di++) { if (string_equal(s->pkg_defs[di], name)) { def = 1; } }
          if (!tmpl && !def && (!it || !it->declared)) { sema_error(s, n, "the definition '%s' could not be found", name.c_str); }
        } else if (dot < 0) {
          Type *it = find_exact(s, string_from_cstr(""), name);
          int def = 0, di;
          for (di = 0; di < s->npkg_defs; di++) { if (string_equal(s->pkg_defs[di], name)) { def = 1; } }
          if (!def && (!it || !it->declared)) { sema_error(s, n, "the definition '%s' could not be found", name.c_str); }
        }
      }
      break;
    case NODE_CLASS:
      if (s->self || s->fn_depth > 0) { sema_error(s, n, "classes cannot be nested"); }
      sema_class(s, n, 0);
      break;
    case NODE_INTERFACE:
      if (s->self || s->fn_depth > 0) { sema_error(s, n, "interfaces cannot be nested"); }
      sema_class(s, n, 1);
      break;
    case NODE_FUNCTION:
      if (s->fn_depth > 0 && (n->as.function.flags & (MOD_PUBLIC | MOD_PRIVATE | MOD_PROTECTED | MOD_INTERNAL | MOD_STATIC | MOD_FINAL | MOD_OVERRIDE))) {
        sema_error(s, n, "a function declared inside another function cannot have modifiers");
      }
      if (n->as.function.name.size && !n->is_closure) {
        declare(s, n->as.function.name, SYM_FUNC,
          type_ref(s, n->as.function.rettype), n, n->as.function.flags);
      }
      sema_function(s, n);
      break;
    case NODE_VAR:
      sema_var(s, n);
      break;
    case NODE_NAMESPACE:
      break;
    case NODE_USENS: {
      /* the names are separated by commas; a name from another package is written with dots, the last part is the namespace */
      const char *c = n->as.import.name.c_str;
      size_t len = n->as.import.name.size;
      size_t from = 0, k;
      for (k = 0; k <= len; k++) {
        if (k == len || c[k] == ',') {
          size_t b = from, e = k, m;
          String one;
          for (m = b; m < e; m++) { if (c[m] == '.') { b = m + 1; } }
          one = string_from_parts(c + b, e - b);
          if (!ns_declared(s, one)) { sema_error(s, n, "undefined namespace '%s'", one.c_str); }
          else { ns_open(s, one); }
          from = k + 1;
        }
      }
      break;
    }
    default:
      sema_stmt(s, n);
      break;
  }
}

static void sema_stmt(Sema *s, Node *n) {
  int i;
  if (!n) { return; }
  s->cur_line = n->line;
  switch (n->type) {
    case NODE_PROGRAM:
      for (i = 0; i < n->as.program.body.count; i++) { sema_decl(s, n->as.program.body.items[i]); }
      break;
    case NODE_BLOCK:
      scope_push(s, 0);
      for (i = 0; i < n->as.block.stmts.count; i++) { sema_decl(s, n->as.block.stmts.items[i]); }
      scope_pop(s);
      break;
    case NODE_EXPRSTMT:
      sema_expr(s, n->as.exprstmt.expr);
      break;
    case NODE_IF:
      sema_expr(s, n->as.if_.cond);
      sema_stmt(s, n->as.if_.then_);
      sema_stmt(s, n->as.if_.else_);
      break;
    case NODE_WHILE:
      sema_expr(s, n->as.while_.cond);
      sema_stmt(s, n->as.while_.body);
      break;
    case NODE_DO:
      sema_stmt(s, n->as.do_.body);
      sema_expr(s, n->as.do_.cond);
      break;
    case NODE_FOR:
      scope_push(s, 0);
      sema_decl(s, n->as.for_.init);
      sema_expr(s, n->as.for_.cond);
      sema_expr(s, n->as.for_.update);
      sema_stmt(s, n->as.for_.body);
      scope_pop(s);
      break;
    case NODE_FORIN:
      scope_push(s, 0);
      sema_decl(s, n->as.forin.decl);
      sema_expr(s, n->as.forin.iter);
      sema_stmt(s, n->as.forin.body);
      scope_pop(s);
      break;
    case NODE_SWITCH:
      sema_expr(s, n->as.switch_.disc);
      {
        int defaults = 0;
        for (i = 0; i < n->as.switch_.cases.count; i++) {
          if (!n->as.switch_.cases.items[i]->as.case_.test) { defaults++; }
        }
        if (defaults > 1) { sema_error(s, n, "a switch can have only one default"); }
      }
      for (i = 0; i < n->as.switch_.cases.count; i++) {
        Node *c = n->as.switch_.cases.items[i];
        sema_expr(s, c->as.case_.test);
        {
          int j;
          for (j = 0; j < c->as.case_.body.count; j++) {
            sema_decl(s, c->as.case_.body.items[j]);
          }
        }
      }
      break;
    case NODE_RETURN:
      if (n->as.ret.value) {
        Type *t = sema_expr(s, n->as.ret.value);
        if (t->kind == TYPE_VOID && s->ret && s->ret->kind == TYPE_VOID && !s->in_ctor) {
          /* return f(); where f returns nothing too */
        } else if (s->in_ctor || (s->ret && s->ret->kind == TYPE_VOID)) {
          sema_error(s, n, "a function that returns nothing cannot return a value");
        } else if (s->ret && s->ret->kind != TYPE_UNKNOWN && !types_compat(s->ret, t)) {
          sema_error(s, n, "return type '%s' does not match '%s'",
            t->name.c_str, s->ret->name.c_str);
        }
      } else if (s->fn_depth > 0 && !s->in_ctor && s->ret && s->ret->kind != TYPE_VOID &&
          s->ret->kind != TYPE_UNKNOWN && s->ret->kind != TYPE_ANY) {
        sema_error(s, n, "this function must return a '%s'", s->ret->name.c_str);
      }
      break;
    case NODE_THROW:
      sema_expr(s, n->as.throw_.value);
      break;
    case NODE_TRY:
      scope_push(s, 0);
      sema_stmt(s, n->as.try_.body);
      scope_pop(s);
      for (i = 0; i < n->as.try_.catches.count; i++) {
        Node *c = n->as.try_.catches.items[i];
        scope_push(s, 0);
        {
          Type *ct = c->as.catch_.type.size ? type_ref(s, c->as.catch_.type) : &t_any;
          c->stype = ct;
          declare(s, c->as.catch_.name, SYM_VAR, ct, c, 0);
        }
        sema_stmt(s, c->as.catch_.body);
        scope_pop(s);
      }
      sema_stmt(s, n->as.try_.finally_);
      break;
    case NODE_LABEL:
      sema_stmt(s, n->as.label.target);
      break;
    case NODE_BREAK:
    case NODE_CONTINUE:
      break;
    case NODE_FUNCTION:
    case NODE_CLASS:
    case NODE_INTERFACE:
    case NODE_VAR:
      sema_decl(s, n);
      break;
    default:
      sema_expr(s, n);
      break;
  }
}

/* The class that holds the methods of a built-in value type (String, Number, Boolean, Function). */
static Type* value_class(Sema *s, Type *t) {
  const char *name = NULL;
  Type *c;
  switch (t->kind) {
    case TYPE_STRING: name = "String"; break;
    case TYPE_BOOL: name = "Boolean"; break;
    case TYPE_INT: case TYPE_UINT: case TYPE_NUMBER: name = "Number"; break;
    case TYPE_FUNCTION: name = "Function"; break;
    default: return NULL;
  }
  c = find_exact(s, GetStr(""), string_from_cstr(name));
  return c && c->declared ? c : NULL;
}

/* Text suggesting the import for a class that exists in another package. */
static const char* import_hint(Sema *s, String name, char *buf, size_t cap) {
  int i;
  for (i = 0; i < s->type_count; i++) {
    Type *t = s->types[i];
    if (t->kind == TYPE_CLASS && t->declared && t->pkg.size && string_equal(t->name, name)) {
      snprintf(buf, cap, " (missing 'import %s.%s;'?)", t->pkg.c_str, t->name.c_str);
      return buf;
    }
  }
  buf[0] = '\0';
  return buf;
}

static Type* sema_expr(Sema *s, Node *n) {
  if (n) { s->cur_line = n->line; }
  Type *t;
  if (!n) { return &t_unknown; }
  t = sema_expr_impl(s, n);
  n->stype = t;
  return t;
}

/* a.b.C written as expressions -> "a.b.C"; fails when the chain contains anything else */
static int flatten_name(Node *n, char *buf, int cap) {
  int len;
  if (n->type == NODE_IDENT) {
    if ((int) n->as.ident.name.size + 1 > cap) { return -1; }
    memcpy(buf, n->as.ident.name.c_str, n->as.ident.name.size);
    buf[n->as.ident.name.size] = '\0';
    return (int) n->as.ident.name.size;
  }
  if (n->type != NODE_MEMBER) { return -1; }
  len = flatten_name(n->as.member.obj, buf, cap);
  if (len < 0 || len + 1 + (int) n->as.member.name.size + 1 > cap) { return -1; }
  buf[len] = '.';
  memcpy(buf + len + 1, n->as.member.name.c_str, n->as.member.name.size);
  buf[len + 1 + n->as.member.name.size] = '\0';
  return len + 1 + (int) n->as.member.name.size;
}

static Type* sema_expr_impl(Sema *s, Node *n) {
  int i;
  switch (n->type) {
    case NODE_NUMBER: return &t_number;
    case NODE_STRING: return &t_string;
    case NODE_BOOL:   return &t_bool;
    case NODE_NULL:   return &t_null;
    case NODE_ARRAY: {
      Type *at = n->as.array.vtype.size ? type_ref(s, n->as.array.vtype) : type_ref(s, GetStr("Array"));
      for (i = 0; i < n->as.array.items.count; i++) { sema_expr(s, n->as.array.items.items[i]); }
      return at;
    }
    case NODE_OBJECT: {
      Type *ot = type_ref(s, GetStr("Object"));
      for (i = 0; i < n->as.object.props.count; i++) {
        sema_expr(s, n->as.object.props.items[i]->as.property.value);
      }
      return ot;
    }
    case NODE_THIS:
      if (s->in_static && s->self) { sema_error(s, n, "'this' cannot be used in a static method"); }
      return s->self ? (s->self->value_of ? s->self->value_of : s->self) : &t_object;
    case NODE_SUPER:
      if (!s->self || s->in_static) { sema_error(s, n, "'super' can only be used in the methods of a class"); }
      return s->self ? (s->self->info && s->self->info->super ? s->self->info->super : s->self) : &t_object;
    case NODE_IDENT: {
      int in_callee = s->in_callee;
      Symbol *sym = lookup_ident(s, n);
      s->in_callee = 0;
      /* class names go through the package-aware type lookup, not the flat symbol table */
      if (sym && sym->kind == SYM_CLASS) { sym = NULL; }
      if (!sym) {
        if (s->self) {
          Field *f;
          check_qualifier(s, n, n->as.ident.name);
          n->as.ident.name = resolve_member(s, s->self, n->as.ident.name);
          f = class_find_field(s->self, n->as.ident.name);
          Method *im;
          if (f) {
            if (s->in_static && !(f->flags & MOD_STATIC)) {
              sema_error(s, n, "'%s' is an instance member and cannot be used in a static method", n->as.ident.name.c_str);
            }
            check_access(s, n, n->as.ident.name, f->owner, f->flags);
            return f->type;
          }
          im = find_plain_method(s->self, n->as.ident.name);
          if (im) {
            if (s->in_static && !(im->flags & MOD_STATIC)) {
              sema_error(s, n, "'%s' is an instance member and cannot be used in a static method", n->as.ident.name.c_str);
            }
            check_access(s, n, n->as.ident.name, im->owner, im->flags);
            return in_callee ? im->type : &t_func;
          }
          im = class_find_accessor(s->self, n->as.ident.name, MOD_GET);
          if (im) {
            if (s->in_static && !(im->flags & MOD_STATIC)) {
              sema_error(s, n, "'%s' is an instance member and cannot be used in a static method", n->as.ident.name.c_str);
            }
            check_access(s, n, n->as.ident.name, im->owner, im->flags);
            return im->type;
          }
        }
        if (string_equal_cstr(n->as.ident.name, "NaN") ||
            string_equal_cstr(n->as.ident.name, "Infinity")) { return &t_number; }
        {
          Type *ct = resolve_visible(s, n->as.ident.name);
          if (ct && ct->kind == TYPE_CLASS && ct->declared) { return ct; }
        }
        if (builtin_type(n->as.ident.name)) { return &t_object; }
        {
          char hint[160];
          sema_error(s, n, "undefined identifier '%s'%s", n->as.ident.name.c_str,
            import_hint(s, n->as.ident.name, hint, sizeof hint));
        }
        return &t_unknown;
      }
      if (s->self && s->in_static) {
        int member = 0;
        int mflags = sym->flags;
        if (sym->kind == SYM_VAR && sym->decl) {
          Field *cf = class_find_field(s->self, n->as.ident.name);
          if (cf && (cf->decl == sym->decl || sym->decl->type == NODE_BLOCK)) { member = 1; mflags = cf->flags; }
        }
        else if (sym->kind == SYM_FUNC && sym->decl && sym->decl->type == NODE_FUNCTION) {
          Method *cm = find_plain_method(s->self, n->as.ident.name);
          member = cm && cm->decl == sym->decl;
        }
        if (member && !(mflags & MOD_STATIC)) {
          sema_error(s, n, "'%s' is an instance member and cannot be used in a static method", n->as.ident.name.c_str);
        }
      }
      if (sym->kind == SYM_FUNC && s->self) {
        Method *g = class_find_accessor(s->self, n->as.ident.name, MOD_GET);
        if (g) { return g->type; }
      }
      if (sym->kind == SYM_FUNC && s->self && string_equal(n->as.ident.name, s->self->name) && !in_callee) {
        /* The class's own name (Date.parse inside Date), not its constructor. */
        return s->self;
      }
      if (sym->kind == SYM_FUNC && !in_callee && sym->decl && sym->decl->type == NODE_FUNCTION) {
        return &t_func;
      }
      return sym->type;
    }
    case NODE_FUNCTION:
      n->is_closure = 1;
      sema_function(s, n);
      return &t_func;
    case NODE_MEMBER: {
      int in_callee = s->in_callee;
      int via_class;
      Type *o, *look;
      Field *f;
      s->in_callee = 0;
      if (n->as.member.obj->type == NODE_MEMBER || n->as.member.obj->type == NODE_IDENT) {
        /* pkg.sub.Class used as an expression: rewrite the chain into a plain class reference */
        char qn[256];
        if (flatten_name(n, qn, (int) sizeof qn) > 0) {
          Node *root = n;
          Symbol *rs;
          while (root->type == NODE_MEMBER) { root = root->as.member.obj; }
          rs = lookup(s, root->as.ident.name);
          if ((!rs || rs->kind == SYM_CLASS) && !(s->self && class_find_field(s->self, root->as.ident.name))) {
            Type *qt = resolve_visible(s, string_from_cstr(qn));
            if (qt && qt->kind == TYPE_CLASS && qt->declared && qualifier_dot(string_from_cstr(qn)) >= 0) {
              n->type = NODE_IDENT;
              n->as.ident.name = string_from_cstr(qn);
              return qt;
            }
          }
          if (!rs && !(s->self && class_find_field(s->self, root->as.ident.name))) {
            Symbol *ps = lookup_key(s, string_from_cstr(qn));
            if (ps && (ps->kind == SYM_FUNC || ps->kind == SYM_VAR || ps->kind == SYM_CONST) && qualifier_dot(ps->name) >= 0) {
              if (sym_hidden(s, ps)) {
                sema_error(s, n, "'%s' is internal to the package '%s'", n->as.member.name.c_str, ps->pkgnode->as.package.name.c_str);
              }
              n->type = NODE_IDENT;
              n->as.ident.name = ps->name;
              s->in_callee = in_callee;
              return sema_expr_impl(s, n);
            }
          }
        }
      }
      o = sema_expr(s, n->as.member.obj);
      look = value_class(s, o);
      if (!look) { look = o; }
      check_qualifier(s, n, n->as.member.name);
      n->as.member.name = resolve_member(s, look, n->as.member.name);
      if (look && look->kind == TYPE_ANY) {
        n->as.member.name = resolve_untyped_member(s, n->as.member.name);
        n->as.member.name = guard_internal(s, n->as.member.name);
      }
      if (look && look->kind == TYPE_ANY && ns_split(n->as.member.name) >= 0 && !strchr(n->as.member.name.c_str, ',')) {
        /* on an untyped value an interface-qualified name is the plain name (the call is looked up by name at run time) */
        int d = ns_split(n->as.member.name);
        String q = string_from_parts(n->as.member.name.c_str, (size_t) d);
        if (!ns_declared(s, q)) {
          n->as.member.name = string_from_parts(n->as.member.name.c_str + d + 2, n->as.member.name.size - (size_t) d - 2);
        }
      }
      if (o->kind == TYPE_ANY && in_callee &&
          (string_equal_cstr(n->as.member.name, "call") || string_equal_cstr(n->as.member.name, "apply"))) {
        return &t_any;
      }
      via_class = is_class_ref(s, n->as.member.obj);
      f = class_find_field(o, n->as.member.name);
      if (f) {
        check_static_use(s, n, n->as.member.name, f->flags, via_class, f->owner);
        check_access(s, n, n->as.member.name, f->owner, f->flags);
        return f->type;
      }
      {
        Method *g = class_find_accessor(look, n->as.member.name, MOD_GET);
        if (g) {
          check_static_use(s, n, n->as.member.name, g->flags, via_class, g->owner);
          check_access(s, n, n->as.member.name, g->owner, g->flags);
          return g->type;
        }
      }
      if (!s->in_assign_target && class_find_accessor(look, n->as.member.name, MOD_SET) &&
          !class_find_field(o, n->as.member.name)) {
        sema_error(s, n, "the property '%s' is write-only", n->as.member.name.c_str);
        return &t_unknown;
      }
      if (s->in_assign_target) {
        Method *st = class_find_accessor(look, n->as.member.name, MOD_SET);
        if (st && st->decl && st->decl->as.function.params.count == 1) {
          check_static_use(s, n, n->as.member.name, st->flags, via_class, st->owner);
          check_access(s, n, n->as.member.name, st->owner, st->flags);
          return param_type_of(s, st->decl, 0);
        }
      }
      {
        Method *m = class_find_method(look, n->as.member.name);
        if (m) {
          if (!(look->kind == TYPE_CLASS && m->owner == g_object_type)) {
            check_static_use(s, n, n->as.member.name, m->flags, via_class, m->owner);
          }
          check_access(s, n, n->as.member.name, m->owner, m->flags);
          return in_callee ? m->type : &t_func;
        }
      }
      if (n->as.member.obj->type == NODE_THIS || n->as.member.obj->type == NODE_SUPER) {
        Field *self = s->self ? class_find_field(s->self, n->as.member.name) : NULL;
        if (self) { return self->type; }
      }
      if (o->kind == TYPE_ANY) { return &t_any; }
      if (n->as.member.obj->type == NODE_SUPER && !(o->kind == TYPE_CLASS && o->info && o->info->dynamic)) {
        sema_error(s, n, "the superclass has no member '%s'", n->as.member.name.c_str);
      }
      if (o->kind == TYPE_CLASS && o->info && o->info->dynamic) { return &t_any; }
      return &t_unknown;
    }
    case NODE_INDEX: {
      Type *o = sema_expr(s, n->as.index.obj);
      Method *m;
      sema_expr(s, n->as.index.index);
      m = class_find_method(o, GetStr("__get"));
      if (m) { return m->type; }
      if (o->kind == TYPE_ANY || (o->kind == TYPE_CLASS && o->info && o->info->dynamic)) { return &t_any; }
      return &t_unknown;
    }
    case NODE_CALL: {
      Type *t;
      Node *decl = NULL;
      if (n->as.call.callee->type == NODE_IDENT &&
          (!lookup(s, n->as.call.callee->as.ident.name) || lookup(s, n->as.call.callee->as.ident.name)->kind == SYM_CLASS)) {
        /* calling an error class as a function builds an error, as `new` does */
        static const char *const errors[] = { "Error", "EvalError", "RangeError", "ReferenceError", "SyntaxError", "TypeError", "URIError",
          "ArgumentError", "SecurityError", "VerifyError", "DefinitionError", "UninitializedError" };
        size_t k;
        for (k = 0; k < sizeof errors / sizeof *errors; k++) {
          if (string_equal_cstr(n->as.call.callee->as.ident.name, errors[k])) {
            NodeList args = n->as.call.args;
            Node *callee = n->as.call.callee;
            n->type = NODE_NEW;
            n->as.new_.callee = callee;
            n->as.new_.args = args;
            return sema_expr_impl(s, n);
          }
        }
      }
      if (n->as.call.callee->type == NODE_MEMBER && !n->dyn && simple_ref(n->as.call.callee->as.member.obj) &&
          !(n->as.call.args.count == 0 && string_equal_cstr(n->as.call.callee->as.member.name, "toString"))) {
        /* A method called on an untyped value that may hold a string, a number or a boolean (which have no vtable): the value is
           tested and the call goes to the method of that type; any other value is called as before. */
        Node *obj = n->as.call.callee->as.member.obj;
        Type *ot;
        s->quiet++;
        ot = sema_expr(s, obj);
        s->quiet--;
        if (ot && ot->kind == TYPE_ANY) {
          static const char *const kinds[] = { "String", "Number", "Boolean" };
          String name = n->as.call.callee->as.member.name;
          Node *orig = arena_alloc_t(s->arena, Node);
          Node *result = orig;
          int k;
          *orig = *n;
          orig->dyn = 1;
          for (k = 2; k >= 0; k--) {
            Type *vc = value_class(s, k == 0 ? &t_string : k == 1 ? &t_number : &t_bool);
            Method *vm = vc ? class_find_method(vc, name) : NULL;
            NodeList *vps = vm && vm->decl ? &vm->decl->as.function.params : NULL;
            if (vm && vm->owner == vc && vps && (vps->count >= n->as.call.args.count || (vps->count && vps->items[vps->count - 1]->as.param.rest))) {
              Node *test = node_new(s->arena, NODE_BINARY, n->line);
              Node *tname = node_new(s->arena, NODE_IDENT, n->line);
              Node *conv = node_new(s->arena, NODE_CALL, n->line);
              Node *cname = node_new(s->arena, NODE_IDENT, n->line);
              Node *member = node_new(s->arena, NODE_MEMBER, n->line);
              Node *call = node_new(s->arena, NODE_CALL, n->line);
              Node *pick = node_new(s->arena, NODE_COND, n->line);
              tname->as.ident.name = string_from_cstr(kinds[k]);
              test->as.binary.op = TOK_IS;
              test->as.binary.left = obj;
              test->as.binary.right = tname;
              cname->as.ident.name = tname->as.ident.name;
              conv->as.call.callee = cname;
              nodelist_push(s->arena, &conv->as.call.args, obj);
              member->as.member.obj = conv;
              member->as.member.name = name;
              call->as.call.callee = member;
              call->as.call.args = n->as.call.args;
              call->dyn = 1;
              pick->as.cond.cond = test;
              pick->as.cond.then_ = call;
              pick->as.cond.else_ = result;
              result = pick;
            }
          }
          if (result != orig) {
            *n = *result;
            return sema_expr_impl(s, n);
          }
        }
      }
      if (n->as.call.callee->type == NODE_IDENT && n->as.call.args.count != 1 && string_equal_cstr(n->as.call.callee->as.ident.name, "Array") &&
          !(lookup(s, n->as.call.callee->as.ident.name) && lookup(s, n->as.call.callee->as.ident.name)->kind != SYM_FUNC &&
            lookup(s, n->as.call.callee->as.ident.name)->kind != SYM_CLASS)) {
        n->type = NODE_NEW;
        return sema_expr(s, n);
      }
      if (n->as.call.callee->type == NODE_IDENT) {
        String cn = n->as.call.callee->as.ident.name;
        Type *ct = NULL;
        if (string_equal_cstr(cn, "String")) { ct = &t_string; }
        else if (string_equal_cstr(cn, "Number")) { ct = &t_number; }
        else if (string_equal_cstr(cn, "int")) { ct = &t_int; }
        else if (string_equal_cstr(cn, "uint")) { ct = &t_uint; }
        else if (string_equal_cstr(cn, "Boolean")) { ct = &t_bool; }
        if (ct) {
          for (i = 0; i < n->as.call.args.count; i++) { sema_expr(s, n->as.call.args.items[i]); }
          return ct;
        }
      }
      if (n->as.call.callee->type == NODE_IDENT && n->as.call.args.count == 1 && string_equal_cstr(n->as.call.callee->as.ident.name, "Object") &&
          !s->in_lib && (!lookup(s, n->as.call.callee->as.ident.name) || lookup(s, n->as.call.callee->as.ident.name)->kind == SYM_CLASS)) {
        /* Object(value) is the value itself, a new object for null */
        sema_expr(s, n->as.call.args.items[0]);
        return &t_any;
      }
      if (n->as.call.callee->type == NODE_IDENT && n->as.call.args.count == 1) {
        /* Type(value): conversion to a class. */
        String cn2 = n->as.call.callee->as.ident.name;
        Type *known = resolve_visible(s, cn2);
        if (known && (known->kind != TYPE_CLASS || !known->declared)) { known = NULL; }
        if (known) {
          Type *at = sema_expr(s, n->as.call.args.items[0]);
          if (at && at->kind == TYPE_CLASS && at->info && known->info && !at->info->is_interface && !known->info->is_interface &&
              at != g_object_type && known != g_object_type && !class_is_a(at, known) && !class_is_a(known, at)) {
            sema_error(s, n, "cannot convert '%s' to the unrelated type '%s'", at->name.c_str, known->name.c_str);
          }
          n->as.call.callee->stype = known;
          n->is_cast = 1;
          return known;
        }
      }
      if (n->as.call.callee->type == NODE_IDENT &&
          string_equal_cstr(n->as.call.callee->as.ident.name, "__cell_load")) {
        if (n->as.call.args.count) { sema_expr(s, n->as.call.args.items[0]); }
        return s->elem_type ? s->elem_type : &t_unknown;
      }
      if (n->as.call.callee->type == NODE_IDENT &&
          (string_equal_cstr(n->as.call.callee->as.ident.name, "__className") ||
           string_equal_cstr(n->as.call.callee->as.ident.name, "__reflect_names") ||
           string_equal_cstr(n->as.call.callee->as.ident.name, "__reflect_all"))) {
        for (i = 0; i < n->as.call.args.count; i++) { sema_expr(s, n->as.call.args.items[i]); }
        return &t_string;
      }
      if (n->as.call.callee->type == NODE_IDENT && string_equal_cstr(n->as.call.callee->as.ident.name, "__reflect_flags")) {
        for (i = 0; i < n->as.call.args.count; i++) { sema_expr(s, n->as.call.args.items[i]); }
        return &t_number;
      }
      if (n->as.call.callee->type == NODE_IDENT && string_equal_cstr(n->as.call.callee->as.ident.name, "__isDynamic")) {
        for (i = 0; i < n->as.call.args.count; i++) { sema_expr(s, n->as.call.args.items[i]); }
        return &t_bool;
      }
      if (n->as.call.callee->type == NODE_IDENT &&
          (string_equal_cstr(n->as.call.callee->as.ident.name, "__reflect_get") ||
           string_equal_cstr(n->as.call.callee->as.ident.name, "__reflect_set"))) {
        for (i = 0; i < n->as.call.args.count; i++) { sema_expr(s, n->as.call.args.items[i]); }
        return string_equal_cstr(n->as.call.callee->as.ident.name, "__reflect_get") ? &t_any : &t_void;
      }
      if (n->as.call.callee->type == NODE_IDENT &&
          (string_equal_cstr(n->as.call.callee->as.ident.name, "__retain_t") ||
           string_equal_cstr(n->as.call.callee->as.ident.name, "__release_t"))) {
        Type *at = n->as.call.args.count ? sema_expr(s, n->as.call.args.items[0]) : &t_unknown;
        return string_equal_cstr(n->as.call.callee->as.ident.name, "__retain_t") ? at : &t_void;
      }
      if (n->as.call.callee->type == NODE_IDENT &&
          (string_equal_cstr(n->as.call.callee->as.ident.name, "__cell_store") ||
           string_equal_cstr(n->as.call.callee->as.ident.name, "__replace_t"))) {
        for (i = 0; i < n->as.call.args.count; i++) { sema_expr(s, n->as.call.args.items[i]); }
        return &t_void;
      }
      s->in_callee = n->as.call.callee->type == NODE_IDENT || n->as.call.callee->type == NODE_MEMBER;
      t = sema_expr(s, n->as.call.callee);
      s->in_callee = 0;
      for (i = 0; i < n->as.call.args.count; i++) { sema_expr(s, n->as.call.args.items[i]); }
      if (n->as.call.callee->type == NODE_IDENT) {
        Symbol *sym = lookup(s, n->as.call.callee->as.ident.name);
        if (sym && sym->kind == SYM_FUNC) { decl = sym->decl; }
      } else if (n->as.call.callee->type == NODE_SUPER) {
        Type *sup = s->self ? s->self->info->super : NULL;
        if (s->self && !s->in_ctor && !s->in_static) { sema_error(s, n, "super(...) can only be called from a constructor"); }
        Method *cm = sup && sup->info ? find_constructor(sup) : NULL;
        if (cm && cm->owner == sup) { decl = cm->decl; }
      } else if (n->as.call.callee->type == NODE_MEMBER) {
        Type *ot = (Type*) n->as.call.callee->as.member.obj->stype;
        Type *vc = ot ? value_class(s, ot) : NULL;
        Method *m = class_find_method(vc ? vc : ot, n->as.call.callee->as.member.name);
        if (m) {
          decl = m->decl;
          check_rest_siblings(s, n, vc ? vc : ot, m);
        }
      }
      if (n->as.call.callee->type == NODE_MEMBER) {
        Type *ot = (Type*) n->as.call.callee->as.member.obj->stype;
        Type *vc = ot ? value_class(s, ot) : NULL;
        Method *g = ot ? class_find_accessor(vc ? vc : ot, n->as.call.callee->as.member.name, MOD_GET) : NULL;
        if (g && g->type && g->type->kind != TYPE_FUNCTION && g->type->kind != TYPE_ANY && g->type->kind != TYPE_UNKNOWN &&
            g->type != g_object_type && g->type->kind != TYPE_OBJECT) {
          sema_error(s, n, "'%s' is a property of type '%s', not a function", n->as.call.callee->as.member.name.c_str, g->type->name.c_str);
        }
      }
      if (decl) {
        validate_call(s, n, &n->as.call.args, decl);
        if (t != &t_unknown) { return t; }
      }
      if (!decl && (t->kind == TYPE_FUNCTION || t->kind == TYPE_ANY)) { return &t_any; }
      return t;
    }
    case NODE_NEW: {
      Type *t;
      Method *ctor;
      if (n->as.new_.callee->type == NODE_IDENT) {
        t = type_ref(s, n->as.new_.callee->as.ident.name);
        n->as.new_.callee->stype = t;
      } else {
        t = sema_expr(s, n->as.new_.callee);
      }
      for (i = 0; i < n->as.new_.args.count; i++) { sema_expr(s, n->as.new_.args.items[i]); }
      ctor = t && t->kind == TYPE_CLASS ? find_constructor(t) : NULL;
      if (ctor && !string_equal_cstr(t->name, "Array")) { validate_call(s, n, &n->as.new_.args, ctor->decl); }
      return t->kind == TYPE_CLASS ? t : &t_object;
    }
    case NODE_UNARY:
      sema_expr(s, n->as.unary.operand);
      if (n->as.unary.op == TOK_NOT) { return &t_bool; }
      if (n->as.unary.op == TOK_TYPEOF) { return &t_string; }
      if (n->as.unary.op == TOK_VOID) { return &t_any; }
      if (n->as.unary.op == TOK_DELETE) { return &t_bool; }
      return &t_number;
    case NODE_UPDATE: {
      Type *ot = sema_expr(s, n->as.unary.operand);
      check_assignable(s, n->as.unary.operand);
      if (s->collect && !s->collect_init_only) { Node *dd = infer_decl_of(s, n->as.unary.operand); if (dd) { infer_add(s, dd, &t_number); } }
      /* x++ is a number, whatever x held */
      return types_numeric(ot) ? ot : &t_number;
    }
    case NODE_BINARY: {
      Type *l = sema_expr(s, n->as.binary.left);
      Type *r = sema_expr(s, n->as.binary.right);
      if (l->kind == TYPE_VOID || (r->kind == TYPE_VOID && n->as.binary.op != TOK_AS && n->as.binary.op != TOK_IS)) {
        sema_error(s, n, "a call that returns nothing cannot be used as a value");
      }
      if (n->as.binary.op == TOK_AS || n->as.binary.op == TOK_IS || n->as.binary.op == TOK_INSTANCEOF) {
        NodeType rt = n->as.binary.right->type;
        if (rt == NODE_NUMBER || rt == NODE_STRING || rt == NODE_BOOL || rt == NODE_NULL || rt == NODE_ARRAY || rt == NODE_OBJECT) {
          sema_error(s, n, "the right side of '%s' must be a type", n->as.binary.op == TOK_AS ? "as" : (n->as.binary.op == TOK_IS ? "is" : "instanceof"));
        }
      }
      if ((n->as.binary.op == TOK_AS || n->as.binary.op == TOK_IS ||
           n->as.binary.op == TOK_INSTANCEOF) && n->as.binary.right->type == NODE_IDENT) {
        r = type_ref(s, n->as.binary.right->as.ident.name);
        n->as.binary.right->stype = r;
      }
      if (n->as.binary.op == TOK_AS) { return r; }
      if (is_compare(n->as.binary.op)) { return &t_bool; }
      if (n->as.binary.op == TOK_ADD && (l == &t_string || r == &t_string)) { return &t_string; }
      if (n->as.binary.op == TOK_ADD && (l->kind == TYPE_ANY || r->kind == TYPE_ANY)) { return &t_any; }
      return &t_number;
    }
    case NODE_LOGICAL: {
      /* a && b and a || b yield one of their operands, as in AS3. */
      Type *l = sema_expr(s, n->as.binary.left);
      Type *r = sema_expr(s, n->as.binary.right);
      if (l == r) { return l; }
      if (types_numeric(l) && types_numeric(r)) { return &t_number; }
      if (l->kind == TYPE_NULL) { return r; }
      if (r->kind == TYPE_NULL) { return l; }
      return &t_any;
    }
    case NODE_ASSIGN: {
      Type *target;
      Type *value;
      s->in_assign_target = n->as.assign.op == TOK_ASSIGN;
      target = sema_expr(s, n->as.assign.target);
      s->in_assign_target = 0;
      value = sema_expr(s, n->as.assign.value);
      check_assignable(s, n->as.assign.target);
      if (s->collect && !s->collect_init_only) {
        Node *dd = infer_decl_of(s, n->as.assign.target);
        if (dd) {
          if (n->as.assign.op == TOK_ASSIGN) { infer_add(s, dd, value); }
          else if (n->as.assign.op == TOK_ADD_ASSIGN && value && value->kind == TYPE_STRING) { infer_add(s, dd, value); }
          else if (!value || (value->kind != TYPE_NUMBER && value->kind != TYPE_INT && value->kind != TYPE_UINT)) { infer_add(s, dd, NULL); }
        }
      }
      if (n->as.assign.op == TOK_ASSIGN && !types_compat(target, value)) {
        sema_error(s, n, "cannot assign '%s' to '%s'",
          value->name.c_str, target->name.c_str);
      }
      return target;
    }
    case NODE_COND:
      sema_expr(s, n->as.cond.cond);
      {
        Type *t = sema_expr(s, n->as.cond.then_);
        Type *e = sema_expr(s, n->as.cond.else_);
        if (e->kind == TYPE_NULL) { return t; }
        if (t->kind == TYPE_NULL) { return e; }
        if (t != e && types_numeric(t) && types_numeric(e)) { return &t_number; }
        if (t->kind == TYPE_ANY && types_numeric(e)) { return &t_number; }
        if (e->kind == TYPE_ANY && types_numeric(t)) { return &t_number; }
        if (t->kind == TYPE_ANY || e->kind == TYPE_ANY) { return &t_any; }
        if (t == e) { return t; }
        if (t->kind == TYPE_CLASS && e->kind == TYPE_CLASS) {
          if (class_is_a(t, e)) { return e; }
          if (class_is_a(e, t)) { return t; }
        }
        return &t_any;
      }
    case NODE_SEQ:
      {
        Type *last = &t_unknown;
        for (i = 0; i < n->as.seq.items.count; i++) { last = sema_expr(s, n->as.seq.items.items[i]); }
        return last;
      }
    case NODE_PROPERTY:
      return sema_expr(s, n->as.property.value);
    default:
      return &t_unknown;
  }
}

static void structure_class(Sema *s, Node *n);

/* Gives a class its superclass (Object when none is written) and the size of the superclass part. */
static void set_superclass(Sema *s, Type *ct, Node *n, int is_iface) {
  ClassInfo *ci = ct->info;
  if (is_iface) { return; }
  if (n->as.class_.superclass) {
    ci->super = type_ref(s, n->as.class_.superclass->as.ident.name);
  } else if (g_object_type && ct != g_object_type && !ct->value_of) {
    ci->super = g_object_type;
  }
  if (ci->super && ci->super->info) {
    ClassInfo *si = ci->super->info;
    if (si->node && !si->structured) {
      /* the superclass may be written after this class, or in another package */
      Node *saved = s->cur_pkgnode;
      enter_package(s, si->pkgnode);
      structure_class(s, si->node);
      enter_package(s, saved);
    }
    if (!ci->field_count) { ci->size = si->size; }
  }
}

/* Lays out the fields and methods of one class (its superclass first). */
static void structure_class(Sema *s, Node *n) {
  int i;
    int is_iface = n->type == NODE_INTERFACE;
    Type *ct;
    ClassInfo *ci;
    Node *body;
    NodeList *list;
    if (!is_iface && n->as.class_.tparams.count > 0) { return; }
    if (n->stype && ((Type*) n->stype)->info && ((Type*) n->stype)->info->structured) { return; }
    ct = type_decl(s, is_iface ? n->as.interface_.name : n->as.class_.name);
    n->stype = ct;
    ci = ct->info;
    ci->is_interface = is_iface;
    declare(s, is_iface ? n->as.interface_.name : n->as.class_.name, SYM_CLASS, ct, n, 0);
    ci->structured = 1;
    ci->node = n;
    ci->pkgnode = s->cur_pkgnode;
    if (!is_iface) { ci->dynamic = (n->as.class_.flags & MOD_DYNAMIC) != 0; }
    set_superclass(s, ct, n, is_iface);
    list = is_iface ? &n->as.interface_.extends : &n->as.class_.interfaces;
    for (i = 0; i < list->count; i++) {
      Type *it = type_ref(s, list->items[i]->as.ident.name);
      if (ci->iface_count == ci->iface_cap) {
        int cap = ci->iface_cap ? ci->iface_cap * 2 : 4;
        Type **items = arena_alloc(s->arena, sizeof(Type*) * (size_t) cap, ARENA_ALIGN);
        if (ci->iface_count) { memcpy(items, ci->ifaces, sizeof(Type*) * (size_t) ci->iface_count); }
        ci->ifaces = items;
        ci->iface_cap = cap;
      }
      ci->ifaces[ci->iface_count++] = it;
    }
    body = is_iface ? n->as.interface_.body : n->as.class_.body;
    if (body && body->type == NODE_BLOCK && !ci->field_count && !ci->method_count) {
      for (i = 0; i < body->as.block.stmts.count; i++) {
        Node *m = body->as.block.stmts.items[i];
        if (m->type == NODE_VAR) {
          int j;
          for (j = 0; j < m->as.var.decls.count; j++) {
            Node *d = m->as.var.decls.items[j];
            Type *ft = d->as.vardecl.type.size ? type_ref(s, d->as.vardecl.type) : &t_any;
            Field *fld;
            d->stype = ft;
            fld = class_add_field(s, ci, d->as.vardecl.name, ft, m->as.var.flags);
            fld->init = d->as.vardecl.init;
            fld->decl = d;
            if ((m->as.var.flags & MOD_CONST) && (m->as.var.flags & MOD_STATIC) && d->as.vardecl.init && ft->kind != TYPE_ANY) {
              Node *iv = d->as.vardecl.init;
              if (iv->type == NODE_NUMBER) { fld->has_const = 1; fld->const_value = iv->as.number.value; }
              else if (iv->type == NODE_BOOL) { fld->has_const = 1; fld->const_value = iv->as.bool_.value ? 1 : 0; }
            }
          }
        } else if (m->type == NODE_FUNCTION && m->as.function.name.size) {
          class_add_method(s, ci, m->as.function.name,
            type_ref(s, m->as.function.rettype), m, m->as.function.flags);
        }
      }
    }
}

static void sema_structure(Sema *s, Node *n) {
  int i;
  if (!n) { return; }
  switch (n->type) {
    case NODE_PROGRAM:
      for (i = 0; i < n->as.program.body.count; i++) {
        s->in_lib = n->as.program.body.items[i]->is_lib;
        enter_package(s, NULL);
        sema_structure(s, n->as.program.body.items[i]);
      }
      break;
    case NODE_PACKAGE:
      enter_package(s, n);
      sema_structure(s, n->as.package.body);
      break;
    case NODE_BLOCK:
      for (i = 0; i < n->as.block.stmts.count; i++) { sema_structure(s, n->as.block.stmts.items[i]); }
      break;
    case NODE_CLASS:
    case NODE_INTERFACE:
      structure_class(s, n);
      break;
    default:
      break;
  }
}

/* First pass: every class gets its type, and every generic class is registered as a template. */
static void sema_predeclare_types(Sema *s, Node *n) {
  int i;
  if (!n) { return; }
  switch (n->type) {
    case NODE_PROGRAM:
      for (i = 0; i < n->as.program.body.count; i++) {
        s->in_lib = n->as.program.body.items[i]->is_lib;
        enter_package(s, NULL);
        sema_predeclare_types(s, n->as.program.body.items[i]);
      }
      break;
    case NODE_PACKAGE:
      enter_package(s, n);
      sema_predeclare_types(s, n->as.package.body);
      break;
    case NODE_BLOCK:
      for (i = 0; i < n->as.block.stmts.count; i++) { sema_predeclare_types(s, n->as.block.stmts.items[i]); }
      break;
    case NODE_CLASS:
      if (n->as.class_.tparams.count > 0) {
        if (s->ntemplates == s->ctem) {
          int cap = s->ctem ? s->ctem * 2 : 8;
          Node **items = arena_alloc(s->arena, sizeof(Node*) * (size_t) cap, ARENA_ALIGN);
          Node **pk = arena_alloc(s->arena, sizeof(Node*) * (size_t) cap, ARENA_ALIGN);
          if (s->ntemplates) {
            memcpy(items, s->templates, sizeof(Node*) * (size_t) s->ntemplates);
            memcpy(pk, s->tmpl_pkg, sizeof(Node*) * (size_t) s->ntemplates);
          }
          s->templates = items;
          s->tmpl_pkg = pk;
          s->ctem = cap;
        }
        n->is_lib = s->in_lib;
        s->templates[s->ntemplates] = n;
        s->tmpl_pkg[s->ntemplates] = s->cur_pkgnode;
        s->ntemplates++;
      } else {
        Type *dt = type_decl(s, n->as.class_.name);
        if (dt->info->node && dt->info->node != n) {
          sema_error(s, n, "duplicate definition of class '%s'", n->as.class_.name.c_str);
        }
        dt->info->node = n;
        dt->info->pkgnode = s->cur_pkgnode;
      }
      break;
    case NODE_INTERFACE: {
      Type *it = type_decl(s, n->as.interface_.name);
      if (it->info->node && it->info->node != n) {
        sema_error(s, n, "duplicate definition of interface '%s'", n->as.interface_.name.c_str);
      }
      it->info->node = n;
      it->info->pkgnode = s->cur_pkgnode;
      break;
    }
    default:
      break;
  }
}

static void add_pkg_def(Sema *s, String name) {
  if (s->npkg_defs == s->cpkg_defs) {
    int cap = s->cpkg_defs ? s->cpkg_defs * 2 : 16;
    String *items = arena_alloc(s->arena, sizeof(String) * (size_t) cap, ARENA_ALIGN);
    if (s->npkg_defs) { memcpy(items, s->pkg_defs, sizeof(String) * (size_t) s->npkg_defs); }
    s->pkg_defs = items;
    s->cpkg_defs = cap;
  }
  s->pkg_defs[s->npkg_defs++] = package_key(s, name);
}

static void sema_predeclare(Sema *s, Node *n) {
  int i;
  if (!n) { return; }
  switch (n->type) {
    case NODE_PROGRAM:
      for (i = 0; i < n->as.program.body.count; i++) {
        s->in_lib = n->as.program.body.items[i]->is_lib;
        enter_package(s, NULL);
        sema_predeclare(s, n->as.program.body.items[i]);
      }
      break;
    case NODE_PACKAGE:
      enter_package(s, n);
      sema_predeclare(s, n->as.package.body);
      break;
    case NODE_BLOCK:
      for (i = 0; i < n->as.block.stmts.count; i++) { sema_predeclare(s, n->as.block.stmts.items[i]); }
      break;
    case NODE_FUNCTION:
      if (n->as.function.name.size) {
        Symbol *old = lookup_key(s, package_key(s, n->as.function.name));
        if (old && old->kind == SYM_FUNC && old->decl != n && !s->in_lib) {
          sema_error(s, n, "duplicate definition of function '%s'", n->as.function.name.c_str);
        }
        declare(s, n->as.function.name, SYM_FUNC,
          type_ref(s, n->as.function.rettype), n, n->as.function.flags);
        add_pkg_def(s, n->as.function.name);
      }
      break;
    case NODE_VAR:
      for (i = 0; i < n->as.var.decls.count; i++) {
        Node *d = n->as.var.decls.items[i];
        add_pkg_def(s, d->as.vardecl.name);
        declare(s, d->as.vardecl.name, (n->as.var.flags & MOD_CONST) ? SYM_CONST : SYM_VAR,
          d->as.vardecl.type.size ? type_ref(s, d->as.vardecl.type) : &t_any, d, n->as.var.flags);
      }
      break;
    case NODE_NAMESPACE:
      add_pkg_def(s, n->as.import.name);
      break;
    default:
      break;
  }
}

/* Declaration rules checked once every class is laid out: duplicate members, inheritance, overrides and
   interface conformance. */

#define MOD_VISIBILITY (MOD_PUBLIC | MOD_PRIVATE | MOD_PROTECTED | MOD_INTERNAL)

static int member_visibility(int flags) {
  int v = flags & MOD_VISIBILITY;
  return v ? v : MOD_INTERNAL;
}

static Type* param_type_of(Sema *s, Node *fn, int i) {
  return type_ref(s, fn->as.function.params.items[i]->as.param.type);
}

/* Whether a type written in an override or an implementation is acceptable for the one it replaces. */
static int signature_type_ok(Type *want, Type *got, int covariant) {
  if (want == got) { return 1; }
  if (want->kind == TYPE_UNKNOWN || got->kind == TYPE_UNKNOWN) { return want->kind == got->kind || want->kind == TYPE_ANY || got->kind == TYPE_ANY; }
  if (want->kind == TYPE_ANY && got->kind == TYPE_ANY) { return 1; }
  if (covariant && (want == g_object_type || want->kind == TYPE_OBJECT)) { return 1; }
  if (covariant && want->kind == TYPE_CLASS && got->kind == TYPE_CLASS) { return class_is_a(got, want); }
  return 0;
}

static int same_signature(Sema *s, Method *a, Method *b) {
  NodeList *pa = &a->decl->as.function.params;
  NodeList *pb = &b->decl->as.function.params;
  int i;
  if (pa->count != pb->count) { return 0; }
  for (i = 0; i < pa->count; i++) {
    if (pa->items[i]->as.param.rest != pb->items[i]->as.param.rest) { return 0; }
    if (!signature_type_ok(param_type_of(s, a->decl, i), param_type_of(s, b->decl, i), 0)) { return 0; }
  }
  return signature_type_ok(type_ref(s, a->decl->as.function.rettype), type_ref(s, b->decl->as.function.rettype), 1);
}

static Method* find_inherited(Type *ct, String name, int accessor) {
  Type *c;
  for (c = ct; c && c->info; c = c->info->super) {
    int i;
    for (i = 0; i < c->info->method_count; i++) {
      Method *m = &c->info->methods[i];
      if (string_equal(m->name, name) && (m->flags & (MOD_GET | MOD_SET)) == accessor && !(m->flags & MOD_PRIVATE)) {
        return m;
      }
    }
  }
  return NULL;
}

static int is_constructor_of(Type *ct, Method *m) {
  return string_equal(m->name, ct->name);
}

static int visibility_count(int flags) {
  int n = 0;
  if (flags & MOD_PUBLIC) { n++; }
  if (flags & MOD_PRIVATE) { n++; }
  if (flags & MOD_PROTECTED) { n++; }
  if (flags & MOD_INTERNAL) { n++; }
  return n;
}

static void validate_members(Sema *s, Type *ct) {
  ClassInfo *ci = ct->info;
  int i, j;
  for (i = 0; i < ci->field_count; i++) {
    Field *a = &ci->fields[i];
    check_qualifier(s, a->decl ? a->decl : ci->node, a->name);
    if (visibility_count(a->flags) > 1) { sema_error(s, a->decl ? a->decl : ci->node, "'%s' has more than one access modifier", a->name.c_str); }
    if (a->flags & MOD_FINAL) { sema_error(s, a->decl ? a->decl : ci->node, "'final' cannot be used on the variable '%s'", a->name.c_str); }
    if (a->flags & MOD_DYNAMIC) { sema_error(s, a->decl ? a->decl : ci->node, "'dynamic' can only be used on classes"); }
    for (j = i + 1; j < ci->field_count; j++) {
      if (string_equal(a->name, ci->fields[j].name)) {
        sema_error(s, ci->node, "duplicate definition of '%s' in class '%s'", a->name.c_str, ct->name.c_str);
      }
    }
    for (j = 0; j < ci->method_count; j++) {
      if (string_equal(a->name, ci->methods[j].name) && ci->methods[j].decl) {
        sema_error(s, ci->methods[j].decl, "'%s' conflicts with a variable of the same name in class '%s'", a->name.c_str, ct->name.c_str);
      }
    }
  }
  for (i = 0; i < ci->method_count; i++) {
    Method *a = &ci->methods[i];
    check_qualifier(s, a->decl ? a->decl : ci->node, a->name);
    for (j = i + 1; j < ci->method_count; j++) {
      Method *b = &ci->methods[j];
      if (!string_equal(a->name, b->name) || !a->decl || !b->decl) { continue; }
      if ((a->flags & (MOD_GET | MOD_SET)) != (b->flags & (MOD_GET | MOD_SET))) {
        if (((a->flags ^ b->flags) & MOD_STATIC) != 0) {
          sema_error(s, b->decl, "'%s' is both static and an instance member of '%s'", a->name.c_str, ct->name.c_str);
        }
        continue;
      }
      sema_error(s, b->decl, "duplicate definition of '%s' in class '%s'", a->name.c_str, ct->name.c_str);
    }
    if (!a->decl) { continue; }
    if (visibility_count(a->flags) > 1) { sema_error(s, a->decl, "'%s' has more than one access modifier", a->name.c_str); }
    if (a->flags & MOD_DYNAMIC) { sema_error(s, a->decl, "'dynamic' can only be used on classes"); }
    if ((a->flags & MOD_NATIVE) && a->decl->as.function.body && !s->in_lib) { sema_error(s, a->decl, "the native function '%s' cannot have a body", a->name.c_str); }
    if (is_constructor_of(ct, a) && (a->flags & MOD_OVERRIDE)) { sema_error(s, a->decl, "a constructor cannot be marked override"); }
    if (ci->is_interface && is_constructor_of(ct, a)) { sema_error(s, a->decl, "an interface cannot have a constructor"); }
    if (is_constructor_of(ct, a) && (a->flags & (MOD_PRIVATE | MOD_PROTECTED | MOD_INTERNAL)) && !(a->flags & (MOD_GET | MOD_SET))) {
      sema_error(s, a->decl, "a constructor can only be declared public");
    }
    if (a->flags & MOD_GET) {
      if (a->decl->as.function.params.count != 0) { sema_error(s, a->decl, "the getter '%s' cannot take parameters", a->name.c_str); }
      if (type_ref(s, a->decl->as.function.rettype)->kind == TYPE_VOID) { sema_error(s, a->decl, "the getter '%s' must return a value", a->name.c_str); }
    }
    if (a->flags & MOD_SET) {
      Type *rt = type_ref(s, a->decl->as.function.rettype);
      if (a->decl->as.function.params.count != 1) { sema_error(s, a->decl, "the setter '%s' takes exactly one parameter", a->name.c_str); }
      if (a->decl->as.function.rettype.size && rt->kind != TYPE_VOID) { sema_error(s, a->decl, "the setter '%s' must return void", a->name.c_str); }
    }
    if (a->flags & MOD_GET) {
      for (j = 0; j < ci->method_count; j++) {
        Method *b = &ci->methods[j];
        if ((b->flags & MOD_SET) && string_equal(a->name, b->name) && b->decl && b->decl->as.function.params.count == 1 &&
            a->decl->as.function.params.count == 0 &&
            !signature_type_ok(type_ref(s, a->decl->as.function.rettype), param_type_of(s, b->decl, 0), 0) &&
            type_ref(s, a->decl->as.function.rettype)->kind != TYPE_ANY && param_type_of(s, b->decl, 0)->kind != TYPE_ANY) {
          sema_error(s, b->decl, "the setter '%s' does not take the type the getter returns", a->name.c_str);
        }
      }
    }
  }
}

static void validate_overrides(Sema *s, Type *ct) {
  ClassInfo *ci = ct->info;
  int i;
  for (i = 0; i < ci->field_count; i++) {
    Field *f = &ci->fields[i];
    Type *c;
    if (ci->super && !(f->flags & MOD_STATIC)) {
      Method *im = find_inherited(ci->super, f->name, 0);
      if (!im) { im = find_inherited(ci->super, f->name, MOD_GET); }
      if (im && im->owner != g_object_type && !(im->flags & MOD_STATIC)) {
        sema_error(s, ci->node, "'%s' in class '%s' conflicts with the inherited method of '%s'", f->name.c_str, ct->name.c_str, im->owner->name.c_str);
      }
    }
    if (f->flags & MOD_STATIC) { continue; }
    for (c = ci->super; c && c->info; c = c->info->super) {
      int j;
      for (j = 0; j < c->info->field_count; j++) {
        Field *sf = &c->info->fields[j];
        if (string_equal(sf->name, f->name) && !(sf->flags & (MOD_PRIVATE | MOD_STATIC))) {
          sema_error(s, ci->node, "'%s' in class '%s' conflicts with the inherited definition in '%s'", f->name.c_str, ct->name.c_str, c->name.c_str);
        }
      }
    }
  }
  for (i = 0; i < ci->method_count; i++) {
    Method *m = &ci->methods[i];
    Method *sm;
    int accessor = m->flags & (MOD_GET | MOD_SET);
    if (!m->decl || is_constructor_of(ct, m)) { continue; }
    if (ci->super && !(m->flags & MOD_STATIC)) {
      Type *c;
      for (c = ci->super; c && c->info; c = c->info->super) {
        int j;
        for (j = 0; j < c->info->field_count; j++) {
          Field *sf = &c->info->fields[j];
          if (string_equal(sf->name, m->name) && !(sf->flags & (MOD_PRIVATE | MOD_STATIC))) {
            sema_error(s, m->decl, "'%s' conflicts with the inherited variable of '%s'", m->name.c_str, c->name.c_str);
          }
        }
      }
    }
    if ((m->flags & MOD_OVERRIDE) && (m->flags & MOD_STATIC)) {
      sema_error(s, m->decl, "'override' cannot be used on the static method '%s'", m->name.c_str);
      continue;
    }
    if (m->flags & MOD_STATIC) { continue; }
    sm = ci->super ? find_inherited(ci->super, m->name, accessor) : NULL;
    if (sm && (sm->flags & MOD_STATIC)) { sm = NULL; }
    if (!sm) {
      if (m->flags & MOD_OVERRIDE) {
        sema_error(s, m->decl, "'%s' is marked override but does not override anything", m->name.c_str);
      }
      continue;
    }
    if (sm->owner != g_object_type && !(m->flags & MOD_OVERRIDE)) {
      sema_error(s, m->decl, "'%s' overrides a method of '%s' and must be marked 'override'", m->name.c_str, sm->owner->name.c_str);
      continue;
    }
    if (sm->flags & MOD_FINAL) {
      sema_error(s, m->decl, "cannot override the final method '%s' of '%s'", m->name.c_str, sm->owner->name.c_str);
      continue;
    }
    if (member_visibility(m->flags) != member_visibility(sm->flags)) {
      sema_error(s, m->decl, "'%s' must have the same visibility as the method it overrides", m->name.c_str);
      continue;
    }
    if (sm->decl && !same_signature(s, sm, m)) {
      sema_error(s, m->decl, "the signature of '%s' does not match the method it overrides in '%s'", m->name.c_str, sm->owner->name.c_str);
    }
  }
}

static void check_implements(Sema *s, Type *ct, Type *iface) {
  ClassInfo *ii = iface->info;
  int i;
  if (!ii) { return; }
  for (i = 0; i < ii->method_count; i++) {
    Method *im = &ii->methods[i];
    Method *impl = find_inherited(ct, im->name, im->flags & (MOD_GET | MOD_SET));
    if (!impl) {
      impl = find_inherited(ct, string_concat(string_concat(iface->name, GetStr("::")), im->name), im->flags & (MOD_GET | MOD_SET));
    }
    if (!im->decl) { continue; }
    if (!impl || !impl->decl) {
      sema_error(s, ct->info->node, "class '%s' does not implement '%s' of interface '%s'", ct->name.c_str, im->name.c_str, iface->name.c_str);
    } else if (impl->flags & MOD_STATIC || (!(impl->flags & MOD_PUBLIC) && ns_split(impl->name) < 0)) {
      sema_error(s, impl->decl, "'%s' implements an interface method and must be public and not static", im->name.c_str);
    } else if (!same_signature(s, im, impl)) {
      sema_error(s, impl->decl, "'%s' does not match the signature declared by interface '%s'", im->name.c_str, iface->name.c_str);
    }
  }
  for (i = 0; i < ii->iface_count; i++) { check_implements(s, ct, ii->ifaces[i]); }
}

static void gather_iface_methods(Type *it, Method **out, int *n, int cap, int depth) {
  int i;
  if (!it || !it->info || depth > 32) { return; }
  for (i = 0; i < it->info->method_count && *n < cap; i++) { out[(*n)++] = &it->info->methods[i]; }
  for (i = 0; i < it->info->iface_count; i++) { gather_iface_methods(it->info->ifaces[i], out, n, cap, depth + 1); }
}

static void validate_header(Sema *s, Type *ct) {
  ClassInfo *ci = ct->info;
  Node *n = ci->node;
  int i;
  {
    int cf = n->type == NODE_INTERFACE ? n->as.interface_.flags : n->as.class_.flags;
    if (cf & (MOD_PRIVATE | MOD_PROTECTED)) { sema_error(s, n, "'%s' must be public or internal", ct->name.c_str); }
    if (visibility_count(cf) > 1) { sema_error(s, n, "'%s' has more than one access modifier", ct->name.c_str); }
  }
  if (ci->is_interface) {
    for (i = 0; i < ci->iface_count; i++) {
      if (ci->ifaces[i]->info && !ci->ifaces[i]->info->is_interface && ci->ifaces[i]->declared) {
        sema_error(s, n, "interface '%s' can only extend interfaces, '%s' is a class", ct->name.c_str, ci->ifaces[i]->name.c_str);
      }
    }
    for (i = 0; i < ci->method_count; i++) {
      Method *m = &ci->methods[i];
      if (!m->decl) { continue; }
      if (m->decl->as.function.body) { sema_error(s, m->decl, "interface method '%s' cannot have a body", m->name.c_str); }
      if (m->flags & (MOD_VISIBILITY | MOD_STATIC)) { sema_error(s, m->decl, "interface method '%s' cannot have modifiers", m->name.c_str); }
    }
    if (ci->field_count) { sema_error(s, n, "interface '%s' cannot declare variables", ct->name.c_str); }
    {
      Method *all[128];
      int total = 0, a, b;
      for (i = 0; i < ci->iface_count; i++) { gather_iface_methods(ci->ifaces[i], all, &total, 128, 0); }
      for (a = 0; a < total; a++) {
        for (b = a + 1; b < total; b++) {
          if (all[a] != all[b] && string_equal(all[a]->name, all[b]->name) && all[a]->decl && all[b]->decl &&
              (all[a]->flags & (MOD_GET | MOD_SET)) == (all[b]->flags & (MOD_GET | MOD_SET)) && all[a]->owner != all[b]->owner &&
              !same_signature(s, all[a], all[b])) {
            sema_error(s, n, "interface '%s' inherits '%s' with two different signatures", ct->name.c_str, all[a]->name.c_str);
          }
        }
      }
    }
    return;
  }
  if (ci->super && ci->super->info && ci->super->declared) {
    ClassInfo *si = ci->super->info;
    if (si->is_interface) {
      sema_error(s, n, "class '%s' cannot extend the interface '%s' (use implements)", ct->name.c_str, ci->super->name.c_str);
    } else if (si->node && si->node->type == NODE_CLASS && (si->node->as.class_.flags & MOD_FINAL)) {
      sema_error(s, n, "class '%s' cannot extend the final class '%s'", ct->name.c_str, ci->super->name.c_str);
    }
  }
  for (i = 0; i < ci->iface_count; i++) {
    Type *it = ci->ifaces[i];
    if (it->info && it->declared && !it->info->is_interface) {
      sema_error(s, n, "class '%s' cannot implement '%s': it is a class, not an interface", ct->name.c_str, it->name.c_str);
    }
  }
  for (i = 0; i < ci->method_count; i++) {
    Method *m = &ci->methods[i];
    if (m->decl && !m->decl->as.function.body && !(m->flags & MOD_NATIVE)) {
      sema_error(s, m->decl, "function '%s' needs a body", m->name.c_str);
    }
  }
}

/* A class that is its own ancestor: reported once and cut so later passes terminate. */
static int iface_reaches(Type *from, Type *target, int depth) {
  int i;
  if (!from || !from->info || depth > 64) { return 0; }
  for (i = 0; i < from->info->iface_count; i++) {
    Type *it = from->info->ifaces[i];
    if (it == target || iface_reaches(it, target, depth + 1)) { return 1; }
  }
  return 0;
}

static void break_cycles(Sema *s) {
  int i;
  for (i = 0; i < s->type_count; i++) {
    Type *ct = s->types[i];
    int k;
    if (!ct->info || !ct->info->node) { continue; }
    for (k = 0; k < ct->info->iface_count; k++) {
      Type *it = ct->info->ifaces[k];
      if (it == ct || iface_reaches(it, ct, 0)) {
        sema_error(s, ct->info->node, "'%s' extends itself through its interfaces", ct->name.c_str);
        ct->info->iface_count = 0;
        break;
      }
    }
  }
  for (i = 0; i < s->type_count; i++) {
    Type *ct = s->types[i];
    Type *c;
    int depth = 0;
    if (!ct->info || !ct->info->node) { continue; }
    for (c = ct->info->super; c && c->info && depth < 1000; c = c->info->super) { depth++; }
    if (depth >= 1000) {
      sema_error(s, ct->info->node, "class '%s' extends itself", ct->name.c_str);
      ct->info->super = NULL;
    }
  }
}

static int cb_super_call(Node *n, void *ud) {
  if (n->type == NODE_FUNCTION) { return 1; }
  if (n->type == NODE_CALL && n->as.call.callee->type == NODE_SUPER) { *(int*) ud = 1; }
  return 0;
}

/* A base class whose constructor needs arguments must be called with them by the subclass constructor. */
static void check_base_constructor(Sema *s, Type *ct) {
  Type *sup = ct->info->super;
  Method *bc, *mc;
  NodeList *ps;
  int i, required = 0, called = 0;
  if (!sup || sup == g_object_type || !sup->info) { return; }
  bc = find_constructor(sup);
  if (!bc || !bc->decl || bc->owner != sup) { return; }
  ps = &bc->decl->as.function.params;
  for (i = 0; i < ps->count; i++) {
    if (!ps->items[i]->as.param.value && !ps->items[i]->as.param.rest) { required++; }
  }
  if (!required) { return; }
  mc = find_constructor(ct);
  if (!mc || !mc->decl || mc->owner != ct) { return; }
  ast_walk(mc->decl->as.function.body, cb_super_call, &called);
  if (!called) {
    sema_error(s, mc->decl, "the constructor of '%s' needs arguments: call super(...) in the constructor of '%s'", sup->name.c_str, ct->name.c_str);
  }
}

static void validate_classes(Sema *s) {
  int i;
  break_cycles(s);
  for (i = 0; i < s->type_count; i++) {
    Type *ct = s->types[i];
    ClassInfo *ci = ct->info;
    Type *c;
    int k;
    if (!ci || !ci->node || !ci->structured || ct->value_of || strstr(ct->name.c_str, ".<")) { continue; }
    enter_package(s, ci->pkgnode);
    validate_header(s, ct);
    validate_members(s, ct);
    if (ci->is_interface) { continue; }
    validate_overrides(s, ct);
    check_base_constructor(s, ct);
    for (c = ct; c && c->info; c = c->info->super) {
      for (k = 0; k < c->info->iface_count; k++) { check_implements(s, ct, c->info->ifaces[k]); }
    }
  }
  enter_package(s, NULL);
}

int sema_run(Arena *arena, Node *root, const char *filename) {
  Sema s;
  int i;
  memset(&s, 0, sizeof(s));
  s.arena = arena;
  s.filename = filename;
  s.types = NULL;
  sema_inst_list.count = 0;
  sema_inst_list.cap = 0;
  sema_inst_list.items = NULL;
  scope_push(&s, 1);
  declare_builtins(&s);
  ast_walk(root, cb_collect_ns, &s);
  sema_predeclare_types(&s, root);
  sema_predeclare(&s, root);
  sema_structure(&s, root);
  s.in_decl = 1;
  {
    /* generic instances named while the classes were still being laid out */
    int pi;
    for (pi = 0; pi < s.npending; pi++) {
      PendingInst pend = s.pending[pi];
      instantiate_generic(&s, pend.t, pend.tmpl, pend.pkg, pend.arg);
    }
    s.npending = 0;
  }
  validate_classes(&s);
  if (root->type == NODE_PROGRAM) {
    for (i = 0; i < root->as.program.body.count; i++) {
      s.in_lib = root->as.program.body.items[i]->is_lib;
      enter_package(&s, NULL);
      sema_decl(&s, root->as.program.body.items[i]);
    }
  }
  {
    int base = 0;
    for (i = 0; i < s.type_count; i++) {
      Type *t = s.types[i];
      if (t->info && !t->info->is_interface && t->info->method_count > 0 && !t->value_of) {
        t->info->vtable_size = s.nslots;
        t->info->vtable_base = base;
        base += s.nslots;
      }
    }
  }
  /* Types that were named but never declared (a missing import, a Flash class, a typo). */
  for (i = 0; i < s.type_count; i++) {
    Type *t = s.types[i];
    if (t->kind == TYPE_CLASS && !t->declared) {
      char hint[160];
      fprintf(stderr, "%s:%d: error: undefined type '%s'%s\n", filename, t->line, t->name.c_str,
        import_hint(&s, t->name, hint, sizeof hint));
      s.errors++;
    }
  }
  return s.errors;
}
