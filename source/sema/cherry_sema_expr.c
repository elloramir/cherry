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

static Type* sema_expr_impl(Sema *s, Node *n) {
  int i;
  switch (n->type) {
    case NODE_NUMBER: return &t_number;
    case NODE_STRING: return &t_string;
    case NODE_BOOL:   return &t_bool;
    case NODE_NULL:   return &t_null;
    case NODE_ARRAY: {
      Type *at = n->as.array.vtype.size ? type_ref(s, n->as.array.vtype) : type_ref(s, GetStr("Array"));
      {
        /* the elements of a typed vector are held to its type, as the write of one is */
        Method *get = n->as.array.vtype.size ? class_find_method(at, GetStr("__get")) : NULL;
        for (i = 0; i < n->as.array.items.count; i++) {
          Type *it = sema_expr(s, n->as.array.items.items[i]);
          if (get && get->type && !types_compat(get->type, it)) {
            sema_error(s, n->as.array.items.items[i], "cannot assign '%s' to '%s'", it->name.c_str, get->type->name.c_str);
          }
        }
      }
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
          string_equal_cstr(n->as.call.callee->as.ident.name, "__cellLoad")) {
        if (n->as.call.args.count) { sema_expr(s, n->as.call.args.items[0]); }
        return s->elem_type ? s->elem_type : &t_unknown;
      }
      if (n->as.call.callee->type == NODE_IDENT &&
          (string_equal_cstr(n->as.call.callee->as.ident.name, "__className") ||
           string_equal_cstr(n->as.call.callee->as.ident.name, "__reflectNames") ||
           string_equal_cstr(n->as.call.callee->as.ident.name, "__reflectAll"))) {
        for (i = 0; i < n->as.call.args.count; i++) { sema_expr(s, n->as.call.args.items[i]); }
        return &t_string;
      }
      if (n->as.call.callee->type == NODE_IDENT && string_equal_cstr(n->as.call.callee->as.ident.name, "__reflectFlags")) {
        for (i = 0; i < n->as.call.args.count; i++) { sema_expr(s, n->as.call.args.items[i]); }
        return &t_number;
      }
      if (n->as.call.callee->type == NODE_IDENT && string_equal_cstr(n->as.call.callee->as.ident.name, "__isDynamic")) {
        for (i = 0; i < n->as.call.args.count; i++) { sema_expr(s, n->as.call.args.items[i]); }
        return &t_bool;
      }
      if (n->as.call.callee->type == NODE_IDENT &&
          (string_equal_cstr(n->as.call.callee->as.ident.name, "__reflectGet") ||
           string_equal_cstr(n->as.call.callee->as.ident.name, "__reflectSet"))) {
        for (i = 0; i < n->as.call.args.count; i++) { sema_expr(s, n->as.call.args.items[i]); }
        return string_equal_cstr(n->as.call.callee->as.ident.name, "__reflectGet") ? &t_any : &t_void;
      }
      if (n->as.call.callee->type == NODE_IDENT &&
          (string_equal_cstr(n->as.call.callee->as.ident.name, "__retainT") ||
           string_equal_cstr(n->as.call.callee->as.ident.name, "__releaseT"))) {
        Type *at = n->as.call.args.count ? sema_expr(s, n->as.call.args.items[0]) : &t_unknown;
        return string_equal_cstr(n->as.call.callee->as.ident.name, "__retainT") ? at : &t_void;
      }
      if (n->as.call.callee->type == NODE_IDENT &&
          (string_equal_cstr(n->as.call.callee->as.ident.name, "__cellStore") ||
           string_equal_cstr(n->as.call.callee->as.ident.name, "__replaceT"))) {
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

