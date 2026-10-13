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
  g_object_type = NULL;
  sema_nmulti = 0;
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
