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
  if (!n->is_closure && n->as.function.params.count > 60) {
    sema_error(s, n, "a function takes at most 60 parameters");
  }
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

