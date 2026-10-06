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

