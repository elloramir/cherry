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

