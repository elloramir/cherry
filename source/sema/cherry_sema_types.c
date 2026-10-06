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

