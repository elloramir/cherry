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

/* Closures
** A function value is a heap object { header[12], table index, env, this }.
** Every function value is called through one ABI: (closure, argc, a0..a5) -> *,
** with boxed arguments and a boxed result. Locals captured by an inner
** function live in heap cells; the closure env is the array of cell pointers. */

#define CG_CLOSURE_ARGS 10
#define CG_CLOSURE_CLASS_ID 0x3FFFFFF0

typedef struct NameSet {
  String *items;
  int count;
  int cap;
} NameSet;

static int nameset_has(NameSet *s, String name) {
  int i;
  for (i = 0; i < s->count; i++) {
    if (string_equal(s->items[i], name)) { return 1; }
  }
  return 0;
}

static void nameset_add(NameSet *s, String name) {
  if (nameset_has(s, name)) { return; }
  if (s->count == s->cap) {
    s->cap = s->cap ? s->cap * 2 : 8;
    s->items = realloc(s->items, sizeof(String) * (size_t) s->cap);
  }
  s->items[s->count++] = name;
}

static int cb_declared(Node *n, void *ud) {
  switch (n->type) {
    case NODE_VARDECL: nameset_add(ud, n->as.vardecl.name); return 0;
    case NODE_CATCH:   nameset_add(ud, n->as.catch_.name); return 0;
    case NODE_FUNCTION:
      if (n->as.function.name.size) { nameset_add(ud, n->as.function.name); }
      return 1;
    default: return 0;
  }
}

static int cb_idents(Node *n, void *ud) {
  if (n->type == NODE_IDENT) { nameset_add(ud, n->as.ident.name); }
  return 0;
}

/* Names used by `fn` (nested functions included) that it does not declare. */
static void cg_free_names(Node *fn, NameSet *out) {
  NameSet decl = {0}, used = {0};
  int i;
  for (i = 0; i < fn->as.function.params.count; i++) {
    nameset_add(&decl, fn->as.function.params.items[i]->as.param.name);
    ast_walk(fn->as.function.params.items[i], cb_idents, &used);
  }
  ast_walk(fn->as.function.body, cb_declared, &decl);
  ast_walk(fn->as.function.body, cb_idents, &used);
  for (i = 0; i < used.count; i++) {
    if (!nameset_has(&decl, used.items[i])) { nameset_add(out, used.items[i]); }
  }
  free(decl.items);
  free(used.items);
}

/* Moves a local into a heap cell (zero or the current value as contents). */
static void cg_cellify(Codegen *cg, CGLocal *l) {
  int cell;
  if (l->is_cell) { return; }
  cell = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
  cg_i32(cg, CG_CELL_VALUE + 8);
  cg_call(cg, cg->import_alloc);
  cg_call(cg, cg->import_retain);
  cg_set(cg, cell);
  cg_get(cg, cell);
  cg_i32(cg, CG_CELL_CLASS_ID);
  cg_store(cg, 0x36, 4, 2);
  if (l->is_ref) {
    cg_get(cg, cell);
    cg_i32(cg, 1);
    cg_store(cg, 0x36, 8, 2);
    cg_get(cg, cell);
    cg_i32(cg, 1);
    cg_store(cg, 0x36, 0, 2);
  }
  cg_get(cg, cell);
  cg_get(cg, l->index);
  if (l->wtype == WASM_F64) { cg_store(cg, 0x39, CG_CELL_VALUE, 3); }
  else {
    if (l->is_ref) { cg_retain(cg); }
    cg_store(cg, 0x36, CG_CELL_VALUE, 2);
  }
  l->index = cell;
  l->is_cell = 1;
  l->owns_cell = 1;
}

static int cb_mark(Node *n, void *ud) {
  Codegen *cg = ud;
  NameSet free_names = {0};
  int i, j;
  if (n->type != NODE_FUNCTION) { return 0; }
  cg_free_names(n, &free_names);
  for (i = 0; i < free_names.count; i++) {
    if (string_equal_cstr(free_names.items[i], "this")) { continue; }
    for (j = 0; j < cg->nlocals; j++) {
      if (string_equal(cg->locals[j].name, free_names.items[i])) { cg_cellify(cg, &cg->locals[j]); }
    }
  }
  free(free_names.items);
  return 1;
}

/* The int and uint variables of a body that no closure captures are kept in i32 locals. Reading one gives the f64 value as before
** (and the conversion is taken out again where an i32 is wanted), so the rest of the code does not see the difference. */
static void cg_narrow_locals(Codegen *cg, int from) {
  int i;
  for (i = from; i < cg->nlocals; i++) {
    CGLocal *l = &cg->locals[i];
    if (l->is_cell || l->narrow || !l->type || (l->type->kind != TYPE_INT && l->type->kind != TYPE_UINT) || l->wtype != WASM_F64) { continue; }
    l->narrow = 1;
    l->is_uint = l->type->kind == TYPE_UINT;
    cg->cur->locals[l->index - cg->nparams] = WASM_I32;
  }
}

static int cb_hoist(Node *n, void *ud);

static int cg_ret_is_void(Node *fn);

static int cg_add_closure(Codegen *cg) {
  int id;
  if (cg->nclosures == cg->cclosures) {
    cg->cclosures = cg->cclosures ? cg->cclosures * 2 : 8;
    cg->closures = realloc(cg->closures, sizeof(CGClosure) * (size_t) cg->cclosures);
  }
  id = cg->nclosures++;
  memset(&cg->closures[id], 0, sizeof(CGClosure));
  wasm_add_func(&cg->wasm, cg->uniform_sig, NULL);
  {
    char nm[32];
    snprintf(nm, sizeof nm, "closure#%d", id);
    cg->wasm.funcs[cg->wasm.nfuncs - 1].dbg_name = string_from_cstr(nm).c_str;
  }
  cg->cur = &cg->wasm.funcs[cg->cur_fidx];
  cg->closures[id].wasm_index = cg->wasm.nimports + cg->wasm.nfuncs - 1;
  return id;
}

/* i32.const of the closure's table slot, patched once the table is laid out. */
static void cg_emit_table_index(Codegen *cg, int id) {
  static const unsigned char pad[5] = { 0x80, 0x80, 0x80, 0x80, 0x00 };
  if (cg->npatches == cg->cpatches) {
    cg->cpatches = cg->cpatches ? cg->cpatches * 2 : 16;
    cg->patches = realloc(cg->patches, sizeof(CGPatch) * (size_t) cg->cpatches);
  }
  cg_op(cg, 0x41);
  cg->patches[cg->npatches].func = cg->cur_fidx;
  cg->patches[cg->npatches].offset = (int) cg->cur->code.len;
  cg->patches[cg->npatches].id = id;
  cg->npatches++;
  wasm_buf_bytes(&cg->cur->code, pad, 5);
}

static void cg_apply_patches(Codegen *cg, int base) {
  int i;
  for (i = 0; i < cg->npatches; i++) {
    unsigned v = (unsigned) (base + cg->patches[i].id);
    unsigned char *at = cg->wasm.funcs[cg->patches[i].func].code.p + cg->patches[i].offset;
    at[0] = (unsigned char) ((v & 0x7F) | 0x80);
    at[1] = (unsigned char) (((v >> 7) & 0x7F) | 0x80);
    at[2] = (unsigned char) (((v >> 14) & 0x7F) | 0x80);
    at[3] = (unsigned char) (((v >> 21) & 0x7F) | 0x80);
    at[4] = (unsigned char) ((v >> 28) & 0x0F);
  }
}

/* Pushes a new function value. `outer` are the cell-pointer locals captured
** (one per cap); this_local is a local holding the bound `this`, or -1. */
static void cg_emit_closure_object(Codegen *cg, int id, const int *outer, int this_local) {
  CGClosure *c = &cg->closures[id];
  int k;
  cg_i32(cg, 24);
  cg_call(cg, cg->import_alloc);
  cg_set(cg, SCR(cg, clo_tmp, WASM_I32));
  cg_get(cg, SCR(cg, clo_tmp, WASM_I32));
  cg_i32(cg, CG_CLOSURE_CLASS_ID);
  cg_store(cg, 0x36, 4, 2);
  if (c->ncaps > 0 || this_local >= 0) {
    cg_get(cg, SCR(cg, clo_tmp, WASM_I32));
    cg_i32(cg, 1);
    cg_store(cg, 0x36, 0, 2);
  }
  cg_get(cg, SCR(cg, clo_tmp, WASM_I32));
  cg_emit_table_index(cg, id);
  cg_store(cg, 0x36, 12, 2);
  if (c->ncaps > 0) {
    cg_i32(cg, 4 * c->ncaps);
    cg_call(cg, cg->import_alloc);
    cg_set(cg, SCR(cg, env_tmp, WASM_I32));
    for (k = 0; k < c->ncaps; k++) {
      cg_get(cg, SCR(cg, env_tmp, WASM_I32));
      cg_get(cg, outer[k]);
      cg_retain(cg);
      cg_store(cg, 0x36, 4 * k, 2);
    }
    cg_get(cg, SCR(cg, clo_tmp, WASM_I32));
    cg_i32(cg, c->ncaps);
    cg_store(cg, 0x36, 8, 2);
    cg_get(cg, SCR(cg, clo_tmp, WASM_I32));
    cg_get(cg, SCR(cg, env_tmp, WASM_I32));
    cg_store(cg, 0x36, 16, 2);
  }
  if (this_local >= 0) {
    cg_get(cg, SCR(cg, clo_tmp, WASM_I32));
    cg_get(cg, this_local);
    cg_retain(cg);
    cg_store(cg, 0x36, 20, 2);
  }
  cg_get(cg, SCR(cg, clo_tmp, WASM_I32));
  cg_note(cg, &t_func);
}

static unsigned char cg_closure_from_fn(Codegen *cg, Node *fn) {
  NameSet free_names = {0};
  int outer[64];
  int id, i, n = 0;
  CGLocal *self_this = cg_local(cg, GetStr("this"));
  CGCap *caps = NULL;
  cg_free_names(fn, &free_names);
  for (i = 0; i < free_names.count && n < 64; i++) {
    CGLocal *l = cg_local(cg, free_names.items[i]);
    if (!l || string_equal_cstr(free_names.items[i], "this")) { continue; }
    if (!l->is_cell) { cg_error(cg, fn, "captured variable is not boxed"); continue; }
    caps = realloc(caps, sizeof(CGCap) * (size_t) (n + 1));
    caps[n].name = l->name;
    caps[n].wtype = l->wtype;
    caps[n].is_ref = l->is_ref;
    caps[n].type = l->type;
    outer[n++] = l->index;
  }
  free(free_names.items);
  id = cg_add_closure(cg);
  cg->closures[id].fn = fn;
  cg->closures[id].self = cg->self;
  cg->closures[id].has_this = self_this != NULL;
  cg->closures[id].caps = caps;
  cg->closures[id].ncaps = n;
  cg_emit_closure_object(cg, id, outer, self_this ? self_this->index : -1);
  return WASM_I32;
}

/* Function value for a declared function/method; this_local binds `this`. */
static unsigned char cg_thunk_value(Codegen *cg, int fi, Type *owner, Node *decl, int this_local) {
  int id = -1, i;
  for (i = 0; i < cg->nclosures; i++) {
    if (cg->closures[i].target == decl && cg->closures[i].target_fi == fi) { id = i; break; }
  }
  if (id < 0) {
    id = cg_add_closure(cg);
    cg->closures[id].target = decl;
    cg->closures[id].target_owner = owner;
    cg->closures[id].target_fi = fi;
  }
  if (this_local >= 0) {
    cg_emit_closure_object(cg, id, NULL, this_local);
    return WASM_I32;
  }
  /* a function that is not bound to an object is one value for the whole program: its closure is made once */
  if (!cg->closures[id].cached) {
    cg->closures[id].cache_global = wasm_add_global(&cg->wasm, WASM_I32);
    cg->closures[id].cached = 1;
  }
  cg_op(cg, 0x23);
  wasm_buf_leb(&cg->cur->code, (uint32_t) cg->closures[id].cache_global);
  cg_op(cg, 0x45);
  cg_if_begin(cg);
  cg_emit_closure_object(cg, id, NULL, -1);
  cg_retain(cg);
  cg_op(cg, 0x24);
  wasm_buf_leb(&cg->cur->code, (uint32_t) cg->closures[id].cache_global);
  cg_block_end(cg);
  cg_op(cg, 0x23);
  wasm_buf_leb(&cg->cur->code, (uint32_t) cg->closures[id].cache_global);
  return WASM_I32;
}

/* Pushes parameter i of `p`, read from the boxed closure arguments. */
static void cg_arg_value(Codegen *cg, Node *p, int i) {
  Type *pt = (Type*) p->stype;
  unsigned char wt = wasm_type_of(pt);
  if (p->as.param.rest) {
    /* ...rest: the arguments from position i on, as an Array */
    int k;
    int rf = cg_func_index(cg, NULL, GetStr("__rest"));
    cg_f64(cg, i);
    cg_get(cg, 1);
    cg_convert(cg, WASM_I32, WASM_F64);
    for (k = 0; k < CG_CLOSURE_ARGS; k++) { cg_get(cg, 2 + k); }
    cg_call(cg, rf);
    return;
  }
  if (i < CG_CLOSURE_ARGS) {
    cg_get(cg, 1);
    cg_i32(cg, i);
    cg_op(cg, 0x4A);
    cg->nlabels++;
    cg_op(cg, 0x04);
    cg_op(cg, wt);
    cg_get(cg, 2 + i);
    if (pt) { cg_coerce_to(cg, &t_any, pt); }
    cg_op(cg, 0x05);
  }
  if (p->as.param.value) {
    unsigned char vw = cg_expr(cg, p->as.param.value);
    if (pt && p->as.param.value->stype) { cg_coerce_to(cg, (Type*) p->as.param.value->stype, pt); }
    else { cg_convert(cg, vw, wt); }
  } else if (wt == WASM_F64) {
    cg_f64(cg, 0);
  } else {
    cg_i32(cg, 0);
  }
  if (i < CG_CLOSURE_ARGS) { cg_block_end(cg); }
}

static void cg_begin_function(Codegen *cg, int wasm_index, int nparams);

static void cg_closure_body(Codegen *cg, int id) {
  CGClosure c = cg->closures[id];
  int i, first_local;
  cg_begin_function(cg, c.wasm_index, 2 + CG_CLOSURE_ARGS);
  cg->self = c.self;
  cg->cur_has_result = 1;
  cg->cur_ret_wtype = WASM_I32;
  cg->cur_ret = &t_any;
  cg->cur_is_closure = 1;
  if (c.target) {
    Node *d = c.target;
    int has_this = c.target_owner && !(d->as.function.flags & MOD_STATIC);
    int req = cg_required_params(&d->as.function.params);
    if (req > 0) {
      /* called with fewer arguments than the function needs */
      cg_get(cg, 1);
      cg_i32(cg, req);
      cg_op(cg, 0x48);
      cg_if_begin(cg);
      cg_i32(cg, cg_string(cg, d->as.function.name));
      cg_f64(cg, req);
      cg_get(cg, 1);
      cg_op(cg, 0xB7);
      cg_call(cg, cg_func_index(cg, NULL, GetStr("__argCountError")));
      cg_exc_check(cg);
      cg_i32(cg, 0);
      cg_op(cg, 0x0F);
      cg_block_end(cg);
    }
    if (has_this) {
      cg_get(cg, 0);
      cg_load(cg, 0x28, 20, 2);
      /* the bound `this` of a value type (Number, Boolean) is boxed, and its methods take the plain value */
      if (c.target_owner->value_of) { cg_coerce_to(cg, &t_any, c.target_owner->value_of); }
    }
    for (i = 0; i < d->as.function.params.count; i++) { cg_arg_value(cg, d->as.function.params.items[i], i); }
    cg_call(cg, c.target_fi);
    cg_exc_check(cg);
    if (cg_ret_is_void(d)) { cg_i32(cg, 0); }
    else { cg_coerce_to(cg, (Type*) d->stype, &t_any); }
    cg_retain(cg);
    cg_set(cg, SCR(cg, vtmp, WASM_I32));
    cg_flush_from(cg, 0, 0);
    cg_get(cg, SCR(cg, vtmp, WASM_I32));
    cg_inline_unretain(cg);
    cg_op(cg, 0x0F);
    cg->cur_is_closure = 0;
    return;
  }
  if (c.has_this) {
    int t = cg_add_local(cg, GetStr("this"), WASM_I32, 0, NULL);
    cg_get(cg, 0);
    cg_load(cg, 0x28, 20, 2);
    cg_set(cg, t);
  }
  if (c.ncaps > 0) {
    int env = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
    cg_get(cg, 0);
    cg_load(cg, 0x28, 16, 2);
    cg_set(cg, env);
    for (i = 0; i < c.ncaps; i++) {
      /* the wasm local holds the cell pointer (i32); the variable itself has the captured type */
      int li = cg_add_local(cg, c.caps[i].name, WASM_I32, c.caps[i].is_ref, c.caps[i].type);
      cg_get(cg, env);
      cg_load(cg, 0x28, 4 * i, 2);
      cg_set(cg, li);
      cg->locals[cg->nlocals - 1].wtype = c.caps[i].wtype;
      cg->locals[cg->nlocals - 1].is_cell = 1;
    }
  }
  for (i = 0; i < c.fn->as.function.params.count; i++) {
    Node *p = c.fn->as.function.params.items[i];
    Type *pt = (Type*) p->stype;
    int li = cg_add_local(cg, p->as.param.name, wasm_type_of(pt), p->as.param.rest != 0, pt);
    cg_arg_value(cg, p, i);
    if (p->as.param.rest) { cg_retain(cg); }
    cg_set(cg, li);
  }
  first_local = cg->nparams + cg->cur->nlocals;
  cg->release_from = first_local;
  cg->fn_body = c.fn->as.function.body;
  cg->nchk = 0;
  {
    int declared = cg->nlocals;
    cg_collect(cg, c.fn->as.function.body);
    ast_walk(c.fn->as.function.body, cb_mark, cg);
    cg_narrow_locals(cg, declared);
  }
  ast_walk(c.fn->as.function.body, cb_hoist, cg);
  cg_stmt(cg, c.fn->as.function.body);
  cg_release_locals(cg, first_local);
  cg_i32(cg, 0);
  cg_op(cg, 0x0F);
  cg->cur_is_closure = 0;
}

static int cb_hoist(Node *n, void *ud) {
  Codegen *cg = ud;
  if (n->type != NODE_FUNCTION) { return 0; }
  if (n->is_closure && n->as.function.name.size) {
    CGLocal *l = cg_local(cg, n->as.function.name);
    if (l) {
      cg_closure_from_fn(cg, n);
      cg_retain(cg);
      cg_local_set(cg, l);
    }
  }
  return 1;
}

/* How many arguments a function needs: up to its last parameter that has no default value and is not ...rest. */
static int cg_required_params(NodeList *ps) {
  int i, req = 0;
  for (i = 0; i < ps->count; i++) { if (!ps->items[i]->as.param.value && !ps->items[i]->as.param.rest) { req = i + 1; } }
  return req;
}

/* Whether the code being generated may call this method of an untyped value: private ones belong to their class, protected ones to it and its subclasses. */
static int cg_method_visible(Codegen *cg, Type *owner, Node *decl) {
  int flags = decl->as.function.flags;
  if (flags & MOD_PRIVATE) { return cg->self == owner; }
  if (flags & MOD_PROTECTED) { return cg->self && class_is_a(cg->self, owner); }
  return 1;
}

static unsigned char cg_sig_key(Method *m, unsigned char *params) {
  NodeList *ps = &m->decl->as.function.params;
  int i;
  memset(params, 0, 16);
  for (i = 0; i < ps->count && i < 15; i++) { params[i] = wasm_type_from_name(ps->items[i]->as.param.type); }
  params[i] = 0xFF;
  return m->decl->as.function.rettype.size && !string_equal_cstr(m->decl->as.function.rettype, "void")
    ? wasm_type_from_name(m->decl->as.function.rettype) : 0;
}

/* Whether the classes that have a method of this name do not agree on its vtable slot and signature: a call on an
** untyped value can then not go through one slot, it looks the method up by name at run time. */
/* The name of a member without the namespace written before it. */
static String cg_base_name(String name) {
  const char *c = strstr(name.c_str, "::");
  return c ? string_from_cstr(c + 2) : name;
}

static int cg_method_name_ambiguous(Codegen *cg, String name) {
  Method *first = NULL;
  unsigned char fp[16], op[16], fr = 0;
  int k;
  if (string_equal_cstr(name, "toString")) { return 0; }
  for (k = 0; k < cg->nfuncs; k++) {
    Type *o = cg->funcs[k].owner;
    Method *m;
    if (!o || !o->info || o->info->is_interface || (cg->funcs[k].decl->as.function.flags & (MOD_STATIC | MOD_GET | MOD_SET))) { continue; }
    if (!string_equal(cg_base_name(cg->funcs[k].name), cg_base_name(name))) { continue; }
    m = class_find_method(o, cg->funcs[k].name);
    if (!m || !m->decl || m->owner != o) { continue; }
    if (!first) { first = m; fr = cg_sig_key(m, fp); continue; }
    if (!string_equal(m->name, first->name)) { return 1; }
    if (m->slot != first->slot || cg_sig_key(m, op) != fr || memcmp(fp, op, sizeof fp) != 0) { return 1; }
  }
  return 0;
}

/* A call on an untyped value that leaves out arguments with default values: the default of the method that runs is meant, so when several
** methods have the name the call looks the method up at run time. */
static int cg_defaults_differ(Codegen *cg, String name, int argc) {
  int k, count = 0, uses = 0;
  if (string_equal_cstr(name, "toString")) { return 0; }
  for (k = 0; k < cg->nfuncs; k++) {
    Type *o = cg->funcs[k].owner;
    Node *d = cg->funcs[k].decl;
    if (!o || !o->info || o->info->is_interface || (d->as.function.flags & (MOD_STATIC | MOD_GET | MOD_SET))) { continue; }
    if (!string_equal(cg->funcs[k].name, name)) { continue; }
    count++;
    if (d->as.function.params.count > argc) { uses = 1; }
  }
  return count > 1 && uses;
}

/* Methods that an untyped value hands out as function values: those whose name cannot be called through a vtable slot. */
static int cg_reflects_method(Codegen *cg, Type *owner, Method *m) {
  if (!m->decl || (m->flags & (MOD_STATIC | MOD_GET | MOD_SET | MOD_PRIVATE | MOD_PROTECTED)) || m->decl->as.function.body == NULL) { return 0; }
  if (string_equal(m->name, owner->name) || string_equal_cstr(m->name, "toString")) { return 0; }
  {
    int i;
    for (i = 0; i < sema_nmulti; i++) { if (string_equal(sema_multi[i], m->name)) { return 1; } }
  }
  return strstr(m->name.c_str, "::") != NULL || cg_method_name_ambiguous(cg, m->name) || cg_defaults_differ(cg, m->name, 0);
}

static int cg_inlinable(Node *decl);

/* A call of a variable that only holds this function literal, with one argument for each parameter, can have the body written at it. */
static int cg_known_call_ok(Node *f, Node *call) {
  NodeList *ps = &f->as.function.params;
  int i;
  if (call->as.call.args.count != ps->count || !cg_inlinable(f)) { return 0; }
  if (!cg_ret_is_void(f) && !f->rtype) { return 0; }
  for (i = 0; i < ps->count; i++) {
    if (ps->items[i]->as.param.rest || ps->items[i]->as.param.value || !ps->items[i]->stype) { return 0; }
  }
  return 1;
}

/* Does this call go through a function value instead of a declared function? */
static int cg_is_closure_call(Codegen *cg, Node *n) {
  Node *callee = n->as.call.callee;
  switch (callee->type) {
    case NODE_IDENT: {
      CGLocal *l = cg_local(cg, callee->as.ident.name);
      Field *f;
      if (l) { return l->type && (l->type->kind == TYPE_FUNCTION || l->type->kind == TYPE_ANY); }
      if (!cg->self || !class_find_field(cg->self, callee->as.ident.name)) {
        /* a variable of the package that holds a function */
        Field *gv = cg_find_gvar(cg, callee->as.ident.name);
        if (gv && gv->type && (gv->type->kind == TYPE_FUNCTION || gv->type->kind == TYPE_ANY)) { return 1; }
      }
      if (!cg->self) { return 0; }
      if (class_find_method(cg->self, callee->as.ident.name)) { return 0; }
      f = class_find_field(cg->self, callee->as.ident.name);
      return f && f->type && (f->type->kind == TYPE_FUNCTION || f->type->kind == TYPE_ANY);
    }
    case NODE_MEMBER: {
      Type *ot = (Type*) callee->as.member.obj->stype;
      Field *f;
      if (callee->as.member.obj->type == NODE_SUPER || !ot) { return 0; }
      if (ot->kind == TYPE_ANY && string_equal_cstr(callee->as.member.name, "call")) { return 1; }
      if (ot->kind == TYPE_STRING) { return 0; }
      if (ot->kind == TYPE_ANY) {
        /* a method of some class, or else a function stored in a property */
        int k;
        if (strchr(callee->as.member.name.c_str, ',')) { return 1; }
        for (k = 0; k < cg->nfuncs; k++) {
          Type *o = cg->funcs[k].owner;
          if (o && o->info && !o->info->is_interface && !(cg->funcs[k].decl->as.function.flags & MOD_STATIC) &&
              cg_method_visible(cg, o, cg->funcs[k].decl) &&
              string_equal(cg->funcs[k].name, callee->as.member.name)) {
            return cg_method_name_ambiguous(cg, callee->as.member.name) || cg_defaults_differ(cg, callee->as.member.name, n->as.call.args.count);
          }
        }
        return 1;
      }
      if (class_find_method(ot, callee->as.member.name)) { return 0; }
      f = class_find_field(ot, callee->as.member.name);
      if (f) { return f->type && (f->type->kind == TYPE_FUNCTION || f->type->kind == TYPE_ANY); }
      /* a dynamic class: a function stored in a property */
      return ot->kind == TYPE_CLASS && ot->info && ot->info->dynamic;
    }
    case NODE_SUPER: case NODE_THIS:
      return 0;
    default:
      return 1;
  }
}

/* The value about to be called as a function must be a closure: anything else (null, undefined, a number, an object) throws. */
static void cg_callable_check(Codegen *cg) {
  int fi = cg_func_index(cg, NULL, GetStr("__notCallable"));
  if (fi < 0) { return; }
  cg_tee(cg, SCR(cg, vtmp, WASM_I32));
  cg_load(cg, 0x28, 4, 2);
  cg_i32(cg, 0x3FFFFFF0);
  cg_op(cg, 0x47);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, vtmp, WASM_I32));
  cg_op(cg, 0x10);
  wasm_buf_leb(&cg->cur->code, (uint32_t) fi);
  cg_exc_check(cg);
  cg_block_end(cg);
  cg_get(cg, SCR(cg, vtmp, WASM_I32));
}

static unsigned char cg_closure_call(Codegen *cg, Node *n) {
  Node *callee = n->as.call.callee;
  int argc = n->as.call.args.count;
  int skip = 0;
  if (callee->type == NODE_MEMBER && callee->as.member.obj->stype &&
      ((Type*) callee->as.member.obj->stype)->kind == TYPE_ANY &&
      string_equal_cstr(callee->as.member.name, "call")) {
    /* f.call(thisArg, a, b): the closure keeps its own `this`. */
    callee = callee->as.member.obj;
    skip = argc > 0 ? 1 : 0;
    argc -= skip;
  }
  int tl = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
  int i;
  if (argc > CG_CLOSURE_ARGS) {
    cg_error(cg, n, "too many arguments for a function value");
    cg_i32(cg, 0);
    return WASM_I32;
  }
  cg_expr(cg, callee);
  cg_callable_check(cg);
  cg_tee(cg, tl);
  cg_i32(cg, argc);
  for (i = 0; i < CG_CLOSURE_ARGS; i++) {
    if (i < argc) {
      Node *a = n->as.call.args.items[i + skip];
      Type *at = (Type*) a->stype;
      cg_expr(cg, a);
      if (at && at->kind != TYPE_ANY) { cg_coerce_to(cg, at, &t_any); }
    } else {
      cg_i32(cg, 0);
    }
  }
  cg_get(cg, tl);
  cg_load(cg, 0x28, 12, 2);
  cg_op(cg, 0x11);
  wasm_buf_leb(&cg->cur->code, (uint32_t) cg->uniform_sig);
  wasm_buf_leb(&cg->cur->code, 0);
  cg_exc_check(cg);
  return WASM_I32;
}

/* Primitive `is` test: pushes an i32. Returns 0 when `ct` is not a primitive. */
/* Leaves 1 when the f64 in `v` is a whole number between lo and hi. */
static void cg_whole_between(Codegen *cg, int v, double lo, double hi) {
  cg_get(cg, v);
  cg_get(cg, v);
  cg_op(cg, 0x9D);
  cg_op(cg, 0x61);
  cg_get(cg, v);
  cg_f64(cg, lo);
  cg_op(cg, 0x66);
  cg_op(cg, 0x71);
  cg_get(cg, v);
  cg_f64(cg, hi);
  cg_op(cg, 0x65);
  cg_op(cg, 0x71);
}

static int cg_is_primitive(Codegen *cg, Node *left, Type *ct) {
  Type *lt = (Type*) left->stype;
  int want_tag;
  if (!ct) { return 0; }
  if (ct->kind == TYPE_FUNCTION) {
    cg_expr(cg, left);
    if (lt && lt->kind == TYPE_ANY) {
      cg_call(cg, cg->import_unbox_ref);
    }
    cg_set(cg, SCR(cg, vtmp2, WASM_I32));
    cg_get(cg, SCR(cg, vtmp2, WASM_I32));
    cg_i32(cg, 0);
    cg_op(cg, 0x47);
    cg_if_begin(cg);
    cg->cur->code.p[cg->cur->code.len - 1] = WASM_I32;
    cg_get(cg, SCR(cg, vtmp2, WASM_I32));
    cg_load(cg, 0x28, 4, 2);
    cg_i32(cg, CG_CLOSURE_CLASS_ID);
    cg_op(cg, 0x46);
    cg_op(cg, 0x05);
    cg_i32(cg, 0);
    cg_block_end(cg);
    return 1;
  }
  switch (ct->kind) {
    case TYPE_STRING: want_tag = 2; break;
    case TYPE_NUMBER: case TYPE_INT: case TYPE_UINT: want_tag = 0; break;
    case TYPE_BOOL: want_tag = 1; break;
    default: return 0;
  }
  if (lt && lt->kind == TYPE_ANY && (ct->kind == TYPE_INT || ct->kind == TYPE_UINT)) {
    /* a number that is whole and fits */
    cg_expr(cg, left);
    cg_set(cg, SCR(cg, vtmp2, WASM_I32));
    cg_get(cg, SCR(cg, vtmp2, WASM_I32));
    cg_call(cg, cg->import_box_tag);
    cg_f64(cg, 0.0);
    cg_op(cg, 0x61);
    cg_get(cg, SCR(cg, vtmp2, WASM_I32));
    cg_call(cg, cg->import_unbox_f64);
    cg_set(cg, SCR(cg, scratch_f, WASM_F64));
    if (ct->kind == TYPE_INT) { cg_whole_between(cg, SCR(cg, scratch_f, WASM_F64), -2147483648.0, 2147483647.0); }
    else { cg_whole_between(cg, SCR(cg, scratch_f, WASM_F64), 0.0, 4294967295.0); }
    cg_op(cg, 0x71);
    return 1;
  }
  if (lt && lt->kind == TYPE_ANY) {
    cg_expr(cg, left);
    cg_call(cg, cg->import_box_tag);
    cg_f64(cg, (double) want_tag);
    cg_op(cg, 0x61);
    return 1;
  }
  if (lt && (lt->kind == TYPE_NUMBER || lt->kind == TYPE_INT || lt->kind == TYPE_UINT) && (ct->kind == TYPE_INT || ct->kind == TYPE_UINT)) {
    cg_expr(cg, left);
    cg_set(cg, SCR(cg, scratch_f, WASM_F64));
    if (ct->kind == TYPE_INT) { cg_whole_between(cg, SCR(cg, scratch_f, WASM_F64), -2147483648.0, 2147483647.0); }
    else { cg_whole_between(cg, SCR(cg, scratch_f, WASM_F64), 0.0, 4294967295.0); }
    return 1;
  }
  cg_expr(cg, left);
  cg_op(cg, 0x1A);
  if (!lt) { cg_i32(cg, 0); return 1; }
  switch (ct->kind) {
    case TYPE_STRING: cg_i32(cg, lt->kind == TYPE_STRING); break;
    case TYPE_BOOL: cg_i32(cg, lt->kind == TYPE_BOOL); break;
    case TYPE_NUMBER:
      cg_i32(cg, lt->kind == TYPE_NUMBER || lt->kind == TYPE_INT || lt->kind == TYPE_UINT);
      break;
    case TYPE_INT: case TYPE_UINT:
      cg_i32(cg, lt->kind == TYPE_INT || lt->kind == TYPE_UINT);
      break;
    default: cg_i32(cg, 0); break;
  }
  return 1;
}

