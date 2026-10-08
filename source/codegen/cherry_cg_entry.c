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

static void cg_register(Codegen *cg, Type *owner, String name, Node *decl, int is_lib) {
  if (cg->nfuncs == cg->cfuncs) {
    cg->cfuncs = cg->cfuncs ? cg->cfuncs * 2 : 8;
    cg->funcs = realloc(cg->funcs, sizeof(CGFunc) * (size_t) cg->cfuncs);
  }
  cg->funcs[cg->nfuncs].name = name;
  cg->funcs[cg->nfuncs].owner = owner;
  cg->funcs[cg->nfuncs].decl = decl;
  cg->funcs[cg->nfuncs].index = -1;
  cg->funcs[cg->nfuncs].is_lib = is_lib;
  cg->nfuncs++;
}

static void cg_release_value(Codegen *cg, Type *t) {
  (void) t;
  cg_tee(cg, SCR(cg, rel_tmp, WASM_I32));
  cg_call(cg, cg->import_release);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, rel_tmp, WASM_I32));
  cg_call(cg, cg->import_gc_free);
  cg_block_end(cg);
}

static int cg_declare(Codegen *cg, Node *fn, Type *owner, const char *export_name) {
  unsigned char params[16];
  int nparams;
  int has_result = 0;
  unsigned char result = 0;
  int type_idx;
  int has_this = owner && !(fn->as.function.flags & MOD_STATIC) ? 1 : 0;
  nparams = cg_fn_sig(fn, has_this ? cg_this_wtype(owner) : 0, params, &has_result, &result);
  type_idx = cg_sig(cg, params, nparams, has_result, result);
  wasm_add_func(&cg->wasm, type_idx, export_name);
  {
    String full = owner ? string_concat(string_concat(owner->name, GetStr(".")), fn->as.function.name) : fn->as.function.name;
    if (fn->as.function.flags & MOD_GET) { full = string_concat(full, GetStr("#get")); }
    if (fn->as.function.flags & MOD_SET) { full = string_concat(full, GetStr("#set")); }
    cg->wasm.funcs[cg->wasm.nfuncs - 1].dbg_name = full.c_str;
  }
  return cg->wasm.nimports + cg->wasm.nfuncs - 1;
}

static int cg_is_constructor(Node *fn, Type *owner) {
  size_t n = fn->as.function.name.size;
  if (!owner || !n) { return 0; }
  if (string_equal(fn->as.function.name, owner->name)) { return 1; }
  /* Generic instances are named "Name.<T>". */
  return owner->name.size > n + 1 &&
    memcmp(owner->name.c_str, fn->as.function.name.c_str, n) == 0 &&
    owner->name.c_str[n] == '.' && owner->name.c_str[n + 1] == '<';
}

static int cg_has_explicit_super(Node *fn) {
  Node *body = fn->as.function.body;
  int i;
  if (!body || body->type != NODE_BLOCK) { return 0; }
  for (i = 0; i < body->as.block.stmts.count; i++) {
    Node *st = body->as.block.stmts.items[i];
    if (st->type == NODE_EXPRSTMT && st->as.exprstmt.expr->type == NODE_CALL &&
        st->as.exprstmt.expr->as.call.callee->type == NODE_SUPER) { return 1; }
  }
  return 0;
}

/* Runs the instance variable initializers, then the implicit super(). */
static void cg_constructor_prologue(Codegen *cg, Node *fn, Type *owner) {
  ClassInfo *ci = owner->info;
  int i;
  if (!ci) { return; }
  for (i = 0; i < ci->field_count; i++) {
    Field *f = &ci->fields[i];
    int base = cg->ntmp;
    if ((f->flags & MOD_STATIC) || !f->init) { continue; }
    cg_get(cg, 0);
    cg_expr(cg, f->init);
    cg_coerce_to(cg, (Type*) f->init->stype, f->type);
    if (is_ref_type(f->type)) { cg_call(cg, cg->import_retain); }
    cg_field_store(cg, f->type, 12 + f->offset);
    cg_flush(cg, base);
  }
  if (ci->super && !cg_has_explicit_super(fn)) {
    int fi = cg_func_index(cg, ci->super, ci->super->name);
    if (fi >= 0) {
      NodeList none = {0};
      cg_get(cg, 0);
      cg_emit_args(cg, &none, cg_func_decl(cg, fi));
      cg_call(cg, fi);
      cg_exc_check(cg);
    }
  }
}

static void cg_begin_function(Codegen *cg, int wasm_index, int nparams) {
  cg->cur_fidx = wasm_index - cg->wasm.nimports;
  cg->inline_used = 0;
  cg->inline_sites = 0;
  cg->cur = &cg->wasm.funcs[cg->cur_fidx];
  cg->nlocals = 0;
  cg->check_pos = -1;
  cg->li_kind = 0;
  cg->nparams = nparams;
  cg->nlabels = 0;
  cg->nbrk = 0;
  cg->ncont = 0;
  cg->pending_label.size = 0;
  cg->pending_label.c_str = NULL;
  memset(&cg->scr, 0xFF, sizeof cg->scr);
  memset(cg->inl_scr, 0xFF, sizeof cg->inl_scr);
  cg->npool = 0;
  cg->ntmp = 0;
  cg->ncatch = 0;
  cg->nfinally = 0;
  cg->cur_is_main = cg->main_index == wasm_index;
}

static void cg_body(Codegen *cg, Node *fn, Type *owner, int wasm_index) {
  unsigned char params[16];
  int nparams;
  int has_result = 0;
  unsigned char result = 0;
  int has_this = owner && !(fn->as.function.flags & MOD_STATIC) ? 1 : 0;
  int i;

  nparams = cg_fn_sig(fn, has_this ? cg_this_wtype(owner) : 0, params, &has_result, &result);
  cg_begin_function(cg, wasm_index, nparams);
  cg->cur_ret = (Type*) fn->stype;
  cg->cur_has_result = has_result;
  cg->cur_ret_wtype = result;
  cg->cur_is_closure = 0;
  if (has_this) {
    cg_locals_room(cg);
    cg->locals[cg->nlocals].name = GetStr("this");
    cg->locals[cg->nlocals].index = 0;
    cg->locals[cg->nlocals].wtype = cg_this_wtype(owner);
    cg->locals[cg->nlocals].is_ref = 0;
    cg->locals[cg->nlocals].is_cell = 0;
    cg->locals[cg->nlocals].owns_cell = 0;
    cg->locals[cg->nlocals].nn = 0;
    cg->locals[cg->nlocals].narrow = 0;
    cg->locals[cg->nlocals].is_uint = 0;
    cg->locals[cg->nlocals].known_fn = NULL;
    cg->locals[cg->nlocals].type = NULL;
    cg->nlocals++;
  }

  for (i = 0; i < fn->as.function.params.count; i++) {
    Node *p = fn->as.function.params.items[i];
    Type *pt = (Type*) p->stype;
    cg_locals_room(cg);
    cg->locals[cg->nlocals].name = p->as.param.name;
    cg->locals[cg->nlocals].index = i + (has_this ? 1 : 0);
    cg->locals[cg->nlocals].wtype = params[i + (has_this ? 1 : 0)];
    cg->locals[cg->nlocals].is_ref = is_ref_type(pt);
    cg->locals[cg->nlocals].is_cell = 0;
    cg->locals[cg->nlocals].owns_cell = 0;
    cg->locals[cg->nlocals].nn = 0;
    cg->locals[cg->nlocals].narrow = 0;
    cg->locals[cg->nlocals].is_uint = 0;
    cg->locals[cg->nlocals].known_fn = NULL;
    cg->locals[cg->nlocals].type = pt;
    cg->nlocals++;
  }

  if (cg->cur_is_main && cg->init_statics >= 0) { cg_call(cg, cg->init_statics); }
  cg->release_from = cg->nparams;
  cg->fn_body = fn->as.function.body;
  cg->nchk = 0;
  {
    int declared = cg->nlocals;
    cg_collect(cg, fn->as.function.body);
    ast_walk(fn->as.function.body, cb_mark, cg);
    cg_narrow_locals(cg, declared);
  }
  ast_walk(fn->as.function.body, cb_hoist, cg);
  if (has_this && cg_is_constructor(fn, owner)) { cg_constructor_prologue(cg, fn, owner); }
  cg_stmt(cg, fn->as.function.body);
  cg_release_locals(cg, cg->nparams);
  if (has_result) {
    if (result == WASM_F64) { cg_f64(cg, 0); } else { cg_i32(cg, 0); }
    cg_op(cg, 0x0F);
  }
}

static int cg_is_cell_load(Node *n) {
  return n->type == NODE_CALL && n->as.call.callee->type == NODE_IDENT && string_equal_cstr(n->as.call.callee->as.ident.name, "__cell_load");
}

static int cg_has_release(Codegen *cg, int from) {
  int i;
  for (i = 0; i < cg->nlocals; i++) {
    if (cg->locals[i].index < from) { continue; }
    if (cg->locals[i].is_cell ? cg->locals[i].owns_cell : cg->locals[i].is_ref) { return 1; }
  }
  return 0;
}

/* Emit a release for every ref-typed local with index >= from. */
static void cg_release_locals(Codegen *cg, int from) {
  int i;
  for (i = cg->nlocals - 1; i >= 0; i--) {
    if (cg->locals[i].index < from) { continue; }
    if (cg->locals[i].is_cell) {
      if (!cg->locals[i].owns_cell) { continue; }
      cg_get(cg, cg->locals[i].index);
      cg_release_value(cg, &t_any);
      continue;
    }
    if (!cg->locals[i].is_ref) { continue; }
    cg_get(cg, cg->locals[i].index);
    cg_release_value(cg, cg->locals[i].type);
  }
}

static const char* cg_export_name(Codegen *cg, String name) {
  char *p = arena_alloc(cg->arena, name.size + 1, 1);
  memcpy(p, name.c_str, name.size);
  p[name.size] = '\0';
  return p;
}

static int cg_native(Codegen *cg, Node *fn, Type *owner) {
  unsigned char params[16];
  int nparams = 0;
  int has_result = 0;
  unsigned char result = 0;
  int i, ti;
  if (owner && !(fn->as.function.flags & MOD_STATIC)) { params[nparams++] = cg_this_wtype(owner); }
  for (i = 0; i < fn->as.function.params.count && nparams < 16; i++) {
    params[nparams++] = wasm_type_from_name(fn->as.function.params.items[i]->as.param.type);
  }
  if (fn->as.function.rettype.size &&
      !string_equal_cstr(fn->as.function.rettype, "void")) {
    has_result = 1;
    result = wasm_type_from_name(fn->as.function.rettype);
  }
  if (!(owner && owner->value_of)) {
    int id = cg_intrinsic_id(fn->as.function.name);
    if (id >= 0) { return CG_INTRINSIC_BASE + id; }
    id = cg_hook_id(fn->as.function.name);
    if (id >= 0) { return CG_HOOK_BASE + id; }
  }
  ti = cg_sig(cg, params, nparams, has_result, result);
  if (owner && owner->value_of) {
    /* natives of String / Number are bound to host functions named str_<method> / num_<method> */
    const char *prefix = owner->value_of->kind == TYPE_STRING ? "str_" : "num_";
    String full = string_concat(string_from_cstr(prefix), fn->as.function.name);
    return wasm_add_import(&cg->wasm, "env", full.c_str, ti);
  }
  if (owner && string_equal_cstr(owner->name, "OpenGL")) {
    /* the natives of OpenGL are bound to host functions named gl_<method>: gl_clear, gl_genBuffer... */
    String full = string_concat(string_from_cstr("gl_"), fn->as.function.name);
    return wasm_add_import(&cg->wasm, "env", full.c_str, ti);
  }
  return wasm_add_import(&cg->wasm, "env",
    cg_export_name(cg, fn->as.function.name), ti);
}

/* Functions and variables directly in a named package are known by "pkg.name", as in the analyzer. */
static String cg_package_key(Codegen *cg, String name) {
  if (!cg->pkg.size) { return name; }
  return string_concat(string_concat(cg->pkg, GetStr(".")), name);
}

/* The code of one class in a reflection function (mode 0 get, 1 set, 2 names, 3 every name, 4 flags): written when the class id of the
** object is the class's. */
static void cg_reflect_class(Codegen *cg, int mode, Type *o) {
  int j;
  cg_get(cg, 0);
  cg_load(cg, 0x28, 4, 2);
  cg_i32(cg, o->info->id);
  cg_op(cg, 0x46);
  cg_if_begin(cg);
  if (mode == 4) {
    /* flags of the property of that name: 1 it exists, 2 only a getter, 4 only a setter, 8 public */
    Type *cc;
    String done[64];
    int ndone = 0, i;
    for (cc = o; cc; cc = cc->info ? cc->info->super : NULL) {
      for (j = 0; j < cc->info->field_count; j++) {
        Field *f = &cc->info->fields[j];
        if ((f->flags & MOD_STATIC) || (f->flags & (MOD_PRIVATE | MOD_PROTECTED)) || f->has_const) { continue; }
        cg_get(cg, 1);
        cg_i32(cg, cg_string(cg, f->name));
        cg_call(cg, cg->import_str_eq);
        cg_if_begin(cg);
        cg_f64(cg, (f->flags & MOD_PUBLIC) ? 9 : 1);
        cg_op(cg, 0x0F);
        cg_block_end(cg);
      }
      for (j = 0; j < cc->info->method_count; j++) {
        Method *am = &cc->info->methods[j];
        Method *g, *st;
        int flags, dup = 0;
        if (!(am->flags & (MOD_GET | MOD_SET)) || (am->flags & (MOD_STATIC | MOD_PRIVATE | MOD_PROTECTED))) { continue; }
        for (i = 0; i < ndone; i++) { if (string_equal(done[i], am->name)) { dup = 1; } }
        if (dup || ndone == 64) { continue; }
        done[ndone++] = am->name;
        g = class_find_accessor(o, am->name, MOD_GET);
        st = class_find_accessor(o, am->name, MOD_SET);
        flags = 1 | (g && !st ? 2 : 0) | (st && !g ? 4 : 0) | ((am->flags & MOD_PUBLIC) ? 8 : 0);
        cg_get(cg, 1);
        cg_i32(cg, cg_string(cg, am->name));
        cg_call(cg, cg->import_str_eq);
        cg_if_begin(cg);
        cg_f64(cg, flags);
        cg_op(cg, 0x0F);
        cg_block_end(cg);
      }
    }
  } else if (mode >= 2) {
    String names = GetStr("");
    Type *cc;
    int first = 1;
    for (cc = o; cc; cc = cc->info ? cc->info->super : NULL) {
      for (j = 0; j < cc->info->field_count; j++) {
        Field *f = &cc->info->fields[j];
        if ((f->flags & MOD_STATIC) || f->has_const || (mode == 2 ? !(f->flags & MOD_PUBLIC) : (f->flags & (MOD_PRIVATE | MOD_PROTECTED)))) { continue; }
        if (!first) { names = string_concat(names, GetStr(",")); }
        names = string_concat(names, f->name);
        first = 0;
      }
    }
    for (cc = o; cc; cc = cc->info ? cc->info->super : NULL) {
      for (j = 0; j < cc->info->method_count; j++) {
        Method *am = &cc->info->methods[j];
        if (!(am->flags & (MOD_GET | MOD_SET)) || (am->flags & MOD_STATIC) ||
            (mode == 2 ? !(am->flags & MOD_PUBLIC) : (am->flags & (MOD_PRIVATE | MOD_PROTECTED)))) { continue; }
        if (!first) { names = string_concat(names, GetStr(",")); }
        names = string_concat(names, am->name);
        first = 0;
      }
    }
    cg_i32(cg, cg_string(cg, names));
    cg_op(cg, 0x0F);
  } else {
    Type *cc;
    for (cc = o; cc; cc = cc->info ? cc->info->super : NULL) {
      for (j = 0; j < cc->info->method_count; j++) {
        Method *am = &cc->info->methods[j];
        if (!(am->flags & (MOD_GET | MOD_SET)) || (am->flags & MOD_STATIC) || (am->flags & (MOD_PRIVATE | MOD_PROTECTED)) || am->func_index < 0) { continue; }
        if ((mode == 0) != ((am->flags & MOD_GET) != 0)) { continue; }
        cg_get(cg, 1);
        cg_i32(cg, cg_string(cg, am->name));
        cg_call(cg, cg->import_str_eq);
        cg_if_begin(cg);
        cg_get(cg, 0);
        if (mode == 0) {
          cg_call_typed(cg, am->func_index, am->type);
          cg_coerce_to(cg, am->type, &t_any);
          cg_op(cg, 0x0F);
        } else {
          Type *pt = (Type*) am->decl->as.function.params.items[0]->stype;
          cg_get(cg, 2);
          cg_coerce_to(cg, &t_any, pt);
          cg_call(cg, am->func_index);
          cg_op(cg, 0x0F);
        }
        cg_block_end(cg);
      }
    }
    if (mode == 0) {
      for (cc = o; cc; cc = cc->info ? cc->info->super : NULL) {
        for (j = 0; j < cc->info->method_count; j++) {
          Method *am = &cc->info->methods[j];
          int fi;
          if (!cg_reflects_method(cg, cc, am)) { continue; }
          fi = cg_func_index(cg, cc, am->name);
          if (fi < 0) { continue; }
          cg_get(cg, 1);
          cg_i32(cg, cg_string(cg, am->name));
          cg_call(cg, cg->import_str_eq);
          cg_if_begin(cg);
          cg_thunk_value(cg, fi, cc, am->decl, 0);
          cg_op(cg, 0x0F);
          cg_block_end(cg);
        }
      }
    }
    for (cc = o; cc; cc = cc->info ? cc->info->super : NULL) {
      for (j = 0; j < cc->info->field_count; j++) {
        Field *f = &cc->info->fields[j];
        if ((f->flags & MOD_STATIC) || (f->flags & (MOD_PRIVATE | MOD_PROTECTED)) || f->has_const) { continue; }
        cg_get(cg, 1);
        cg_i32(cg, cg_string(cg, f->name));
        cg_call(cg, cg->import_str_eq);
        cg_if_begin(cg);
        if (mode == 0) {
          cg_get(cg, 0);
          cg_field_load(cg, f->type, 12 + f->offset);
          cg_coerce_to(cg, f->type, &t_any);
          cg_op(cg, 0x0F);
        } else {
          cg_get(cg, 0);
          cg_get(cg, 2);
          cg_coerce_to(cg, &t_any, f->type);
          if (is_ref_type(f->type)) { cg_call(cg, cg->import_retain); }
          cg_field_store(cg, f->type, 12 + f->offset);
          cg_op(cg, 0x0F);
        }
        cg_block_end(cg);
      }
    }
  }
  cg_block_end(cg);
}


/* The reflection function of a mode over the classes in `l` (sorted by class id): the class of the object is found by halving. */
static void cg_reflect_tree(Codegen *cg, int mode, Type **l, int lo, int hi) {
  int i, mid;
  if (hi - lo <= 4) {
    for (i = lo; i < hi; i++) { cg_reflect_class(cg, mode, l[i]); }
    return;
  }
  mid = (lo + hi) / 2;
  cg_get(cg, 0);
  cg_load(cg, 0x28, 4, 2);
  cg_i32(cg, l[mid]->info->id);
  cg_op(cg, 0x49);
  cg_if_begin(cg);
  cg_reflect_tree(cg, mode, l, lo, mid);
  cg_op(cg, 0x05);
  cg_reflect_tree(cg, mode, l, mid, hi);
  cg_block_end(cg);
}

static int cg_class_id_order(const void *a, const void *b) {
  return (*(Type* const*) a)->info->id - (*(Type* const*) b)->info->id;
}

/* The classes that a reflection function has something to say about, by class id. */
static Type** cg_reflect_classes(Codegen *cg, int *count) {
  Type **list = NULL;
  int n = 0, cap = 0, k, j;
  for (k = 0; k < cg->nfuncs; k++) {
    Type *o = cg->funcs[k].owner;
    Type *c;
    int any = 0;
    if (!o || !o->info || o->info->is_interface) { continue; }
    for (j = 0; j < n; j++) { if (list[j] == o) { break; } }
    if (j < n) { continue; }
    for (c = o; c; c = c->info ? c->info->super : NULL) {
      for (j = 0; j < c->info->field_count; j++) {
        Field *f = &c->info->fields[j];
        if (!((f->flags & MOD_STATIC) || (f->flags & (MOD_PRIVATE | MOD_PROTECTED)) || f->has_const)) { any = 1; }
      }
      for (j = 0; j < c->info->method_count; j++) {
        if (cg_reflects_method(cg, c, &c->info->methods[j]) || (c->info->methods[j].flags & (MOD_GET | MOD_SET))) { any = 1; }
      }
    }
    if (!any) { continue; }
    if (n == cap) { cap = cap ? cap * 2 : 64; list = realloc(list, sizeof(Type*) * (size_t) cap); }
    list[n++] = o;
  }
  if (n > 1) { qsort(list, (size_t) n, sizeof(Type*), cg_class_id_order); }
  *count = n;
  return list;
}


static void cg_walk(Codegen *cg, Node *n) {
  int i;
  if (!n) { return; }
  switch (n->type) {
    case NODE_PROGRAM:
      for (i = 0; i < n->as.program.body.count; i++) { cg_walk(cg, n->as.program.body.items[i]); }
      break;
    case NODE_PACKAGE:
      if (n->as.package.body) { n->as.package.body->is_lib = n->is_lib; }
      cg->pkg = n->as.package.name;
      cg_walk(cg, n->as.package.body);
      cg->pkg = GetStr("");
      break;
    case NODE_BLOCK:
      for (i = 0; i < n->as.block.stmts.count; i++) {
        n->as.block.stmts.items[i]->is_lib = n->is_lib;
        cg_walk(cg, n->as.block.stmts.items[i]);
      }
      break;
    case NODE_IMPORT:
    case NODE_USENS:
    case NODE_NAMESPACE:
    case NODE_INTERFACE:
      break;
    case NODE_FUNCTION:
      if (n->as.function.name.size) {
        cg_register(cg, NULL, cg_package_key(cg, n->as.function.name), n, n->is_lib);
        if (n->as.function.flags & MOD_NATIVE) {
          cg->funcs[cg->nfuncs - 1].index = cg_native(cg, n, NULL);
        }
      }
      break;
    case NODE_VAR: {
      for (i = 0; i < n->as.var.decls.count; i++) {
        Node *d = n->as.var.decls.items[i];
        Field *f = calloc(1, sizeof(Field));
        f->name = d->as.vardecl.name;
        f->type = (Type*) d->stype;
        f->flags = n->as.var.flags | MOD_STATIC;
        f->init = d->as.vardecl.init;
        f->global_index = -1;
        if ((n->as.var.flags & MOD_CONST) && d->as.vardecl.init && d->stype && ((Type*) d->stype)->kind != TYPE_ANY &&
            d->as.vardecl.init->type == NODE_NUMBER) {
          f->has_const = 1;
          f->const_value = d->as.vardecl.init->as.number.value;
        } else if ((n->as.var.flags & MOD_CONST) && d->as.vardecl.init && d->stype && ((Type*) d->stype)->kind != TYPE_ANY &&
                 d->as.vardecl.init->type == NODE_BOOL) {
          f->has_const = 1;
          f->const_value = d->as.vardecl.init->as.bool_.value ? 1 : 0;
        } else {
          f->global_index = wasm_add_global(&cg->wasm, wasm_type_of(f->type));
          if (f->init) {
            if (cg->nstatics == cg->cstatics) {
              cg->cstatics = cg->cstatics ? cg->cstatics * 2 : 8;
              cg->statics = realloc(cg->statics, sizeof(CGStatic) * (size_t) cg->cstatics);
            }
            cg->statics[cg->nstatics].owner = NULL;
            cg->statics[cg->nstatics].field = f;
            cg->statics[cg->nstatics].stmt = NULL;
            cg->nstatics++;
          }
        }
        if (cg->ngvars == cg->cgvars) {
          cg->cgvars = cg->cgvars ? cg->cgvars * 2 : 8;
          cg->gvars = realloc(cg->gvars, sizeof(CGGlobalVar) * (size_t) cg->cgvars);
        }
        cg->gvars[cg->ngvars].name = cg_package_key(cg, f->name);
        cg->gvars[cg->ngvars].field = f;
        cg->ngvars++;
      }
      break;
    }
    case NODE_CLASS: {
      Type *ct = (Type*) n->stype;
      Node *body;
      if (n->as.class_.tparams.count > 0 || !ct) { break; }
      body = n->as.class_.body;
      if (ct && ct->info) {
        int k;
        for (k = 0; k < ct->info->field_count; k++) {
          Field *fd = &ct->info->fields[k];
          if ((fd->flags & MOD_STATIC) && !fd->has_const && fd->global_index < 0) {
            fd->global_index = wasm_add_global(&cg->wasm, wasm_type_of(fd->type));
            if (fd->init) {
              if (cg->nstatics == cg->cstatics) {
                cg->cstatics = cg->cstatics ? cg->cstatics * 2 : 8;
                cg->statics = realloc(cg->statics, sizeof(CGStatic) * (size_t) cg->cstatics);
              }
              cg->statics[cg->nstatics].owner = ct;
              cg->statics[cg->nstatics].field = fd;
              cg->statics[cg->nstatics].stmt = NULL;
              cg->nstatics++;
            }
          }
        }
      }
      if (body && body->type == NODE_BLOCK) {
        /* statements written in the class body run once, after the static variables, when the program starts */
        for (i = 0; i < body->as.block.stmts.count; i++) {
          Node *m = body->as.block.stmts.items[i];
          if (m->type == NODE_FOR || m->type == NODE_FORIN || m->type == NODE_IF || m->type == NODE_WHILE || m->type == NODE_DO ||
              m->type == NODE_EXPRSTMT || m->type == NODE_SWITCH || m->type == NODE_TRY ||
              (m->type == NODE_BLOCK && m->as.block.stmts.count > 0)) {
            if (cg->nstatics == cg->cstatics) {
              cg->cstatics = cg->cstatics ? cg->cstatics * 2 : 8;
              cg->statics = realloc(cg->statics, sizeof(CGStatic) * (size_t) cg->cstatics);
            }
            cg->statics[cg->nstatics].owner = ct;
            cg->statics[cg->nstatics].field = NULL;
            cg->statics[cg->nstatics].stmt = m;
            cg->nstatics++;
          }
        }
        for (i = 0; i < body->as.block.stmts.count; i++) {
          Node *m = body->as.block.stmts.items[i];
          if (m->type == NODE_FUNCTION && m->as.function.name.size) {
            cg_register(cg, ct, m->as.function.name, m, n->is_lib);
            if (m->as.function.flags & MOD_NATIVE) {
              cg->funcs[cg->nfuncs - 1].index = cg_native(cg, m, ct);
            }
          }
        }
      }
      break;
    }
    default:
      cg_error(cg, n, "top-level construct not supported yet");
      break;
  }
}

unsigned char* codegen_build(Arena *arena, Node *root, const char *filename,
    size_t *out_size, int *out_errors, const Cherry_Target *target) {
  Codegen cg;
  unsigned char p_i32[1] = { WASM_I32 };
  unsigned char p_f64[1] = { WASM_F64 };
  int t_trace, t_trace_num, t_strlen;
  int t_alloc, t_ref, t_refs;
  int t_concat, t_numstr;
  unsigned char p_i32_i32[2] = { WASM_I32, WASM_I32 };
  unsigned char *buf;

  memset(&cg, 0, sizeof(cg));
  cg.arena = arena;
  cg.filename = filename;
  wasm_init(&cg.wasm);
  cg.wasm.memory_min = 2;
  cg.wasm.memory_max = 65535;
  cg.data_next = CG_DATA_BASE;
  cg.exc_global = wasm_add_global(&cg.wasm, WASM_I32);

  t_trace = cg_sig(&cg, p_i32, 1, 0, 0);
  t_trace_num = cg_sig(&cg, p_f64, 1, 0, 0);
  t_strlen = cg_sig(&cg, p_i32, 1, 1, WASM_I32);
  t_alloc = cg_sig(&cg, p_i32, 1, 1, WASM_I32);
  t_ref = cg_sig(&cg, p_i32, 1, 1, WASM_I32);
  t_refs = cg_sig(&cg, p_i32, 1, 1, WASM_I32);
  t_concat = cg_sig(&cg, p_i32_i32, 2, 1, WASM_I32);
  t_numstr = cg_sig(&cg, p_f64, 1, 1, WASM_I32);
  cg.import_trace = wasm_add_import(&cg.wasm, "env", "trace", t_trace);
  cg.import_trace_num = wasm_add_import(&cg.wasm, "env", "trace_num", t_trace_num);
  cg.import_alloc = CG_HOOK_BASE + HOOK_ALLOC;
  cg.import_retain = CG_HOOK_BASE + HOOK_RETAIN;
  cg.import_release = CG_HOOK_BASE + HOOK_RELEASE;
  cg.import_gc_free = CG_HOOK_BASE + HOOK_FREE;
  cg.import_numstr = CG_HOOK_BASE + HOOK_NUMSTR;
  cg.import_str_of_box = CG_HOOK_BASE + HOOK_STR_OF_BOX;
  {
    int t_boxf = cg_sig(&cg, p_f64, 1, 1, WASM_I32);
    int t_boxr = cg_sig(&cg, p_i32_i32, 2, 1, WASM_I32);
    int t_unboxf = cg_sig(&cg, p_i32, 1, 1, WASM_F64);
    int t_unboxr = cg_sig(&cg, p_i32, 1, 1, WASM_I32);
    cg.import_box_f64 = CG_HOOK_BASE + HOOK_BOX_F64;
    cg.import_box_ref = CG_HOOK_BASE + HOOK_BOX_REF;
    cg.import_box_tag = CG_HOOK_BASE + HOOK_BOX_TAG;
    cg.import_truthy = CG_HOOK_BASE + HOOK_TRUTHY;
    cg.import_value_equal = CG_HOOK_BASE + HOOK_VALUE_EQUAL;
    cg.import_unbox_f64 = CG_HOOK_BASE + HOOK_UNBOX_F64;
    cg.import_unbox_ref = CG_HOOK_BASE + HOOK_UNBOX_REF;
  }

  {
    unsigned char pu[2 + CG_CLOSURE_ARGS];
    int pk;
    for (pk = 0; pk < 2 + CG_CLOSURE_ARGS; pk++) { pu[pk] = WASM_I32; }
    cg.uniform_sig = cg_sig(&cg, pu, 2 + CG_CLOSURE_ARGS, 1, WASM_I32);
  }

  cg_walk(&cg, root);
  {
    int k;
    for (k = 0; k < sema_inst_list.count; k++) { cg_walk(&cg, sema_inst_list.items[k]); }
  }

  cg.main_index = -1;
  {
    int i;
    int prepass_main = -1;
    for (i = 0; i < cg.nfuncs; i++) {
      CGFunc *f = &cg.funcs[i];
      if (f->is_lib || !f->owner || f->owner->pkg.size) { continue; }
      if (string_equal_cstr(f->owner->name, "Main") && string_equal(f->name, f->owner->name)) { prepass_main = i; break; }
    }
    if (prepass_main < 0) {
      cg_error(&cg, NULL, "no entry point: declare a top-level class Main with a constructor");
    }
    int ctor_entry = prepass_main >= 0 && cg.funcs[prepass_main].owner &&
      !(cg.funcs[prepass_main].decl->as.function.flags & MOD_STATIC) &&
      cg_is_constructor(cg.funcs[prepass_main].decl, cg.funcs[prepass_main].owner);
    int entry_wrapper = -1;
    for (i = 0; i < cg.nfuncs; i++) {
      CGFunc *f = &cg.funcs[i];
      const char *exp = NULL;
      if (f->decl->as.function.flags & MOD_NATIVE) { continue; }
      if (i == prepass_main && !ctor_entry) { exp = "main"; }
      f->index = cg_declare(&cg, f->decl, f->owner, exp);
      if (f->owner && f->owner->info) {
        int k;
        for (k = 0; k < f->owner->info->method_count; k++) {
          Method *me = &f->owner->info->methods[k];
          if (me->decl == f->decl) { me->func_index = f->index; }
        }
      }
    }
    wasm_add_func(&cg.wasm, cg_sig(&cg, p_i32, 1, 1, WASM_I32), NULL);
    cg.classname_fn = cg.wasm.nimports + cg.wasm.nfuncs - 1;
    wasm_add_func(&cg.wasm, cg_sig(&cg, p_i32, 1, 0, 0), NULL);
    cg.destroy_fn = cg.wasm.nimports + cg.wasm.nfuncs - 1;
    wasm_add_func(&cg.wasm, cg_sig(&cg, p_i32, 1, 1, WASM_I32), NULL);
    cg.dynamic_fn = cg.wasm.nimports + cg.wasm.nfuncs - 1;
    /* string primitives live in the lib (Text.as) */
    cg.import_concat = cg_func_index(&cg, NULL, GetStr("__strConcat"));
    cg.import_str_eq = cg_func_index(&cg, NULL, GetStr("__strEqual"));
    cg.import_strcmp = cg_func_index(&cg, NULL, GetStr("__strCompare"));
    wasm_add_func(&cg.wasm, cg_sig(&cg, p_i32_i32, 2, 1, WASM_I32), NULL);
    cg.reflect_get_fn = cg.wasm.nimports + cg.wasm.nfuncs - 1;
    {
      unsigned char p3[3] = { WASM_I32, WASM_I32, WASM_I32 };
      wasm_add_func(&cg.wasm, cg_sig(&cg, p3, 3, 0, 0), NULL);
      cg.reflect_set_fn = cg.wasm.nimports + cg.wasm.nfuncs - 1;
    }
    wasm_add_func(&cg.wasm, cg_sig(&cg, p_i32, 1, 1, WASM_I32), NULL);
    cg.reflect_names_fn = cg.wasm.nimports + cg.wasm.nfuncs - 1;
    wasm_add_func(&cg.wasm, cg_sig(&cg, p_i32, 1, 1, WASM_I32), NULL);
    cg.reflect_all_fn = cg.wasm.nimports + cg.wasm.nfuncs - 1;
    wasm_add_func(&cg.wasm, cg_sig(&cg, p_i32_i32, 2, 1, WASM_F64), NULL);
    cg.reflect_flags_fn = cg.wasm.nimports + cg.wasm.nfuncs - 1;
    cg.init_statics = -1;
    if (cg.nstatics > 0) {
      wasm_add_func(&cg.wasm, cg_sig(&cg, NULL, 0, 0, 0), NULL);
      cg.init_statics = cg.wasm.nimports + cg.wasm.nfuncs - 1;
    }
    if (ctor_entry) {
      /* The entry point is a constructor: main() creates the instance first. */
      wasm_add_func(&cg.wasm, cg_sig(&cg, NULL, 0, 0, 0), "main");
      entry_wrapper = cg.wasm.nimports + cg.wasm.nfuncs - 1;
    }
    cg.main_index = entry_wrapper >= 0 ? entry_wrapper
      : (prepass_main >= 0 ? cg.funcs[prepass_main].index : -1);
    for (i = 0; i < cg.nfuncs; i++) {
      CGFunc *f = &cg.funcs[i];
      if (f->decl->as.function.flags & MOD_NATIVE) { continue; }
      cg.self = f->owner;
      cg_body(&cg, f->decl, f->owner, f->index);
      cg.self = NULL;
      if (f->owner && f->owner->info) {
        int k;
        for (k = 0; k < f->owner->info->method_count; k++) {
          Method *me = &f->owner->info->methods[k];
          if (me->decl == f->decl) { me->func_index = f->index; }
        }
      }
    }
    if (entry_wrapper >= 0) {
      CGFunc *f = &cg.funcs[prepass_main];
      ClassInfo *ci = f->owner->info;
      int obj;
      cg_begin_function(&cg, entry_wrapper, 0);
      cg.cur_ret = NULL;
      cg.cur_has_result = 0;
      cg.cur_ret_wtype = 0;
      cg.cur_is_closure = 0;
      cg.self = NULL;
      obj = wasm_add_local(cg.cur, WASM_I32);
      if (cg.init_statics >= 0) { cg_call(&cg, cg.init_statics); }
      cg_i32(&cg, 12 + ci->size);
      cg_call(&cg, cg.import_alloc);
      cg_call(&cg, cg.import_retain);
      cg_tee(&cg, obj);
      cg_i32(&cg, cg_needs_destroy(ci->type));
      cg_store(&cg, 0x36, 0, 2);
      cg_get(&cg, obj);
      cg_i32(&cg, ci->id);
      cg_store(&cg, 0x36, 4, 2);
      cg_get(&cg, obj);
      cg_i32(&cg, ci->vtable_base);
      cg_store(&cg, 0x36, 8, 2);
      cg_get(&cg, obj);
      {
        NodeList none = {0};
        cg_emit_args(&cg, &none, f->decl);
      }
      cg_call(&cg, f->index);
      cg_exc_check(&cg);
    }
    {
      /* Reflection over the instance fields and accessors: get/set by name, the lists of names and the flags of a name. */
      int mode, ncls;
      Type **cls = cg_reflect_classes(&cg, &ncls);
      for (mode = 0; mode < 5; mode++) {
        int fn = mode == 0 ? cg.reflect_get_fn : (mode == 1 ? cg.reflect_set_fn : (mode == 2 ? cg.reflect_names_fn :
          (mode == 3 ? cg.reflect_all_fn : cg.reflect_flags_fn)));
        cg_begin_function(&cg, fn, (mode == 0 || mode == 4) ? 2 : (mode == 1 ? 3 : 1));
        cg.cur_ret = NULL;
        cg.cur_has_result = mode != 1;
        cg.cur_ret_wtype = mode == 4 ? WASM_F64 : WASM_I32;
        cg.cur_is_closure = 0;
        cg_reflect_tree(&cg, mode, cls, 0, ncls);
        if (mode == 0) { cg_i32(&cg, 0); cg_op(&cg, 0x0F); }
        else if (mode == 4) { cg_f64(&cg, 0); cg_op(&cg, 0x0F); }
        else if (mode >= 2) { cg_i32(&cg, cg_string(&cg, GetStr(""))); cg_op(&cg, 0x0F); }
      }
      free(cls);
    }
    {
      /* __className: the name of the class of an instance, from the class id in its header. */
      Type *seen[256];
      int nseen = 0, k, j;
      cg_begin_function(&cg, cg.classname_fn, 1);
      cg.cur_ret = &t_string;
      cg.cur_has_result = 1;
      cg.cur_ret_wtype = WASM_I32;
      cg.cur_is_closure = 0;
      for (k = 0; k < cg.nfuncs && nseen < 256; k++) {
        Type *o = cg.funcs[k].owner;
        if (!o || !o->info || o->info->is_interface || strstr(o->name.c_str, ".<") != NULL) { continue; }
        for (j = 0; j < nseen; j++) { if (seen[j] == o) { break; } }
        if (j < nseen) { continue; }
        seen[nseen++] = o;
        cg_get(&cg, 0);
        cg_load(&cg, 0x28, 4, 2);
        cg_i32(&cg, o->info->id);
        cg_op(&cg, 0x46);
        cg_if_begin(&cg);
        cg_i32(&cg, cg_string(&cg, o->name));
        cg_op(&cg, 0x0F);
        cg_block_end(&cg);
      }
      cg_i32(&cg, cg_string(&cg, GetStr("Object")));
      cg_op(&cg, 0x0F);
    }
    {
      /* __isDynamic: whether the class of an instance was declared dynamic (properties can be added to it). */
      Type *seen[256];
      int nseen = 0, k, j;
      cg_begin_function(&cg, cg.dynamic_fn, 1);
      cg.cur_ret = &t_bool;
      cg.cur_has_result = 1;
      cg.cur_ret_wtype = WASM_I32;
      cg.cur_is_closure = 0;
      for (k = 0; k < cg.nfuncs && nseen < 256; k++) {
        Type *o = cg.funcs[k].owner;
        if (!o || !o->info || o->info->is_interface || !o->info->dynamic || strstr(o->name.c_str, ".<") != NULL) { continue; }
        for (j = 0; j < nseen; j++) { if (seen[j] == o) { break; } }
        if (j < nseen) { continue; }
        seen[nseen++] = o;
        cg_get(&cg, 0);
        cg_load(&cg, 0x28, 4, 2);
        cg_i32(&cg, o->info->id);
        cg_op(&cg, 0x46);
        cg_if_begin(&cg);
        cg_i32(&cg, 1);
        cg_op(&cg, 0x0F);
        cg_block_end(&cg);
      }
      cg_i32(&cg, 0);
      cg_op(&cg, 0x0F);
    }
    {
      /* __destroy: releases the reference fields of an instance whose count reached zero. */
      Type **cls = NULL;
      int ncls = 0, ccls = 0, k, j, minid = 0, maxid = -1, span, *idx, end_idx;
      Type **by_id;
      cg_begin_function(&cg, cg.destroy_fn, 1);
      cg.cur_ret = NULL;
      cg.cur_has_result = 0;
      cg.cur_ret_wtype = 0;
      cg.cur_is_closure = 0;
      for (k = 0; k < cg.nfuncs; k++) {
        Type *o = cg.funcs[k].owner;
        if (!o || !o->info || o->info->is_interface) { continue; }
        for (j = 0; j < ncls; j++) { if (cls[j] == o) { break; } }
        if (j < ncls) { continue; }
        if (ncls == ccls) { ccls = ccls ? ccls * 2 : 16; cls = realloc(cls, sizeof(Type*) * (size_t) ccls); }
        cls[ncls++] = o;
      }
      for (k = 0; k < ncls; k++) {
        if (maxid < 0 || cls[k]->info->id < minid) { minid = cls[k]->info->id; }
        if (cls[k]->info->id > maxid) { maxid = cls[k]->info->id; }
      }
      span = maxid - minid + 1;
      {
        int kk = wasm_add_local(cg.cur, WASM_I32) + cg.nparams;
        int nn = wasm_add_local(cg.cur, WASM_I32) + cg.nparams;
        int ee = wasm_add_local(cg.cur, WASM_I32) + cg.nparams;
        int bo, lo;
        int wc = cg_func_index(&cg, NULL, GetStr("weakClear"));
        if (wc >= 0) {
          cg_get(&cg, 0); cg_i32(&cg, -4); cg_op(&cg, 0x6A); cg_load(&cg, 0x28, 0, 2);
          cg_i32(&cg, 0x20000000); cg_op(&cg, 0x71);
          cg_if_begin(&cg);
          cg_get(&cg, 0); cg_op(&cg, 0xB8);
          cg_call(&cg, wc);
          cg_block_end(&cg);
        }
        cg_get(&cg, 0); cg_load(&cg, 0x28, 4, 2); cg_i32(&cg, CG_CELL_CLASS_ID); cg_op(&cg, 0x46);
        cg_if_begin(&cg);
        cg_get(&cg, 0); cg_load(&cg, 0x28, 8, 2);
        cg_if_begin(&cg);
        cg_get(&cg, 0); cg_load(&cg, 0x28, CG_CELL_VALUE, 2);
        cg_release_value(&cg, &t_any);
        cg_block_end(&cg);
        cg_op(&cg, 0x0F);
        cg_block_end(&cg);
        cg_get(&cg, 0); cg_load(&cg, 0x28, 4, 2); cg_i32(&cg, CG_CLOSURE_CLASS_ID); cg_op(&cg, 0x46);
        cg_if_begin(&cg);
        cg_get(&cg, 0); cg_load(&cg, 0x28, 16, 2); cg_set(&cg, ee);
        cg_get(&cg, 0); cg_load(&cg, 0x28, 8, 2); cg_set(&cg, nn);
        cg_i32(&cg, 0); cg_set(&cg, kk);
        cg_get(&cg, ee);
        cg_if_begin(&cg);
        cg_block_begin(&cg, 0); bo = cg.nlabels - 1;
        cg_block_begin(&cg, 1); lo = cg.nlabels - 1;
        cg_get(&cg, kk); cg_get(&cg, nn); cg_op(&cg, 0x4F);
        cg_br_if(&cg, bo);
        cg_get(&cg, ee); cg_get(&cg, kk); cg_i32(&cg, 2); cg_op(&cg, 0x74); cg_op(&cg, 0x6A);
        cg_load(&cg, 0x28, 0, 2);
        cg_release_value(&cg, &t_any);
        cg_get(&cg, kk); cg_i32(&cg, 1); cg_op(&cg, 0x6A); cg_set(&cg, kk);
        cg_br(&cg, lo);
        cg_block_end(&cg);
        cg_block_end(&cg);
        cg_get(&cg, ee);
        cg_hook_plain(&cg, HOOK_HEAP_FREE);
        cg_block_end(&cg);
        cg_get(&cg, 0); cg_load(&cg, 0x28, 20, 2);
        cg_release_value(&cg, &t_any);
        cg_op(&cg, 0x0F);
        cg_block_end(&cg);
      }
      if (ncls > 0) {
        by_id = calloc((size_t) span, sizeof(Type*));
        idx = malloc(sizeof(int) * (size_t) span);
        for (k = 0; k < ncls; k++) { by_id[cls[k]->info->id - minid] = cls[k]; }
        cg_block_begin(&cg, 0); end_idx = cg.nlabels - 1;
        for (k = span - 1; k >= 0; k--) { cg_block_begin(&cg, 0); idx[k] = cg.nlabels - 1; }
        cg_get(&cg, 0);
        cg_load(&cg, 0x28, 4, 2);
        cg_i32(&cg, minid);
        cg_op(&cg, 0x6B);
        cg_op(&cg, 0x0E);
        wasm_buf_leb(&cg.cur->code, (uint32_t) span);
        for (k = 0; k < span; k++) { wasm_buf_leb(&cg.cur->code, (uint32_t) k); }
        wasm_buf_leb(&cg.cur->code, (uint32_t) span);
        for (k = 0; k < span; k++) {
          Type *c = by_id[k];
          cg_block_end(&cg);
          if (c) {
            Method *dm = class_find_method(c, GetStr("dispose"));
            if (dm && dm->decl && !(dm->flags & MOD_STATIC) && dm->decl->as.function.params.count == 0) {
              int di = cg_func_index(&cg, dm->owner, dm->name);
              if (di >= 0) { cg_get(&cg, 0); cg_call(&cg, di); }
            }
          }
          for (; c; c = c->info ? c->info->super : NULL) {
            for (j = 0; j < c->info->field_count; j++) {
              Field *f = &c->info->fields[j];
              if ((f->flags & MOD_STATIC) || !is_ref_type(f->type)) { continue; }
              cg_get(&cg, 0);
              cg_field_load(&cg, f->type, 12 + f->offset);
              cg_release_value(&cg, f->type);
            }
          }
          cg_br(&cg, end_idx);
        }
        cg_block_end(&cg);
        free(by_id);
        free(idx);
      }
      free(cls);
    }
    if (cg.init_statics >= 0) {
      int k;
      cg_begin_function(&cg, cg.init_statics, 0);
      cg.cur_ret = NULL;
      cg.cur_has_result = 0;
      cg.cur_ret_wtype = 0;
      cg.cur_is_closure = 0;
      for (k = 0; k < cg.nstatics; k++) {
        Field *fd = cg.statics[k].field;
        int base;
        cg.self = cg.statics[k].owner;
        if (cg.statics[k].stmt) {
          cg_collect(&cg, cg.statics[k].stmt);
          cg_stmt(&cg, cg.statics[k].stmt);
          continue;
        }
        base = cg.ntmp;
        cg_expr(&cg, fd->init);
        cg_coerce_to(&cg, (Type*) fd->init->stype, fd->type);
        if (is_ref_type(fd->type)) { cg_call(&cg, cg.import_retain); }
        cg_op(&cg, 0x24);
        wasm_buf_leb(&cg.cur->code, (uint32_t) fd->global_index);
        cg_flush(&cg, base);
      }
      cg.self = NULL;
    }
    while (cg.ndone_closures < cg.nclosures) {
      cg_closure_body(&cg, cg.ndone_closures++);
    }
    if (target && target->callback_count) {
      Type *base = NULL;
      unsigned char params[1] = { WASM_I32 };
      int sig, dispatch, report, held;
      size_t k;
      for (i = 0; i < cg.nfuncs; i++) {
        Type *owner = cg.funcs[i].owner;
        if (owner && string_equal_cstr(owner->name, target->base_class)) {
          base = owner;
          break;
        }
      }
      if (!base) {
        cg_error(&cg, NULL, "target callback class not found");
      } else {
        sig = cg_sig(&cg, params, 1, 1, WASM_I32);
        dispatch = wasm_add_func(&cg.wasm, sig, target->dispatcher_export);
        cg.cur = &cg.wasm.funcs[dispatch];
        cg.nlabels = 0;
        report = cg_func_index(&cg, NULL, GetStr("__reportUncaught"));
        held = wasm_add_local(cg.cur, WASM_I32) + 1;
        for (k = 0; k < target->callback_count; k++) {
          String name = string_from_parts(target->callbacks[k].method,
              strlen(target->callbacks[k].method));
          Method *method = class_find_method(base, name);
          int fi;
          if (!method || !(method->flags & MOD_STATIC)) {
            cg_error(&cg, NULL, "target callback method not found (it must be static)");
            continue;
          }
          if (method->decl->as.function.params.count != 0 || !cg_ret_is_void(method->decl)) {
            cg_error(&cg, method->decl, "target callbacks must have signature void()");
            continue;
          }
          fi = cg_func_index(&cg, method->owner, method->name);
          if (fi < 0) { continue; }
          cg_get(&cg, 0);
          cg_i32(&cg, (int) k);
          cg_op(&cg, 0x46);
          cg_if_begin(&cg);
          cg_call(&cg, fi);
          cg_block_end(&cg);
        }
        /* an exception that nobody caught is reported, as it is for `main`, and the runtime is told with a 1 */
        cg_gget(&cg, cg.exc_global);
        cg_if_begin(&cg);
        if (report >= 0) {
          cg_gget(&cg, cg.exc_global);
          cg_set(&cg, held);
          cg_i32(&cg, 0);
          cg_gset(&cg, cg.exc_global);
          cg_get(&cg, held);
          cg_call(&cg, report);
        }
        cg_i32(&cg, 1);
        cg_op(&cg, 0x0F);
        cg_block_end(&cg);
        cg_i32(&cg, 0);
      }
    }
  }


  {
    Type **classes = NULL;
    int nc = 0, cc = 0;
    int i2, j;
    for (i2 = 0; i2 < cg.nfuncs; i2++) {
      Type *o = cg.funcs[i2].owner;
      if (!o || !o->info || o->info->vtable_size <= 0) { continue; }
      for (j = 0; j < nc; j++) { if (classes[j] == o) { break; } }
      if (j == nc) {
        if (nc == cc) { cc = cc ? cc * 2 : 8; classes = realloc(classes, sizeof(Type*) * (size_t) cc); }
        classes[nc++] = o;
      }
    }
    for (i2 = 1; i2 < nc; i2++) {
      Type *key = classes[i2];
      j = i2 - 1;
      while (j >= 0 && classes[j]->info->vtable_base > key->info->vtable_base) {
        classes[j + 1] = classes[j];
        j--;
      }
      classes[j + 1] = key;
    }
    for (i2 = 0; i2 < nc; i2++) {
      Type *o = classes[i2];
      int slot;
      for (slot = 0; slot < o->info->vtable_size; slot++) {
        Method *m = class_find_method_slot(o, slot);
        int fi = !m ? -1 : ((m->flags & (MOD_GET | MOD_SET)) ? m->func_index : cg_func_index(&cg, m->owner, m->name));
        wasm_add_elem(&cg.wasm, fi < 0 ? 0 : fi);
      }
    }
    free(classes);
  }
  {
    int base = cg.wasm.nelems, k;
    for (k = 0; k < cg.nclosures; k++) { wasm_add_elem(&cg.wasm, cg.closures[k].wasm_index); }
    cg_apply_patches(&cg, base);
  }



  if (cg.errors) {
    *out_errors = cg.errors;
    return NULL;
  }
  {
    /* The heap starts after the string literals; the lib reads its start from address 4. */
    int heap_base = (cg.data_next + 0xFFFF) & ~0xFFFF;
    {
      int hi;
      for (hi = 0; hi < cg.nhb; hi++) {
        unsigned char *at = cg.wasm.funcs[cg.hb[hi].func].code.p + cg.hb[hi].offset;
        unsigned v = (unsigned) heap_base;
        at[0] = (unsigned char) ((v & 0x7F) | 0x80);
        at[1] = (unsigned char) (((v >> 7) & 0x7F) | 0x80);
        at[2] = (unsigned char) (((v >> 14) & 0x7F) | 0x80);
        at[3] = (unsigned char) (((v >> 21) & 0x7F) | 0x80);
        at[4] = (unsigned char) ((v >> 28) & 0x0F);
      }
    }
    unsigned char *word = arena_alloc(cg.arena, 4, 1);
    int pages = (heap_base >> 16) + 1;
    word[0] = (unsigned char) heap_base; word[1] = (unsigned char) (heap_base >> 8);
    word[2] = (unsigned char) (heap_base >> 16); word[3] = (unsigned char) (heap_base >> 24);
    wasm_add_data(&cg.wasm, 4, (const char*) word, 4);
    if (pages > cg.wasm.memory_min) { cg.wasm.memory_min = pages; }
  }
  free(cg.locals);
  free(cg.strings);
  free(cg.funcs);
  buf = wasm_finish(&cg.wasm, out_size);
  *out_errors = 0;
  return buf;
}
