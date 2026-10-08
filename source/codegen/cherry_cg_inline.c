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

/* Calls to small functions are replaced by their bodies: no call, no argument passing, and the checks of the callee that the
** arguments make useless are left to the wasm engine. Only bodies of a few statements without loops, closures or try. */
typedef struct { int ok; int size; Node *decl; } InlineScan;

static int cb_inline_scan(Node *n, void *ud) {
  InlineScan *sc = ud;
  NodeList *ps = &sc->decl->as.function.params;
  int i;
  sc->size++;
  switch (n->type) {
    case NODE_FUNCTION: case NODE_TRY: case NODE_SWITCH: case NODE_WHILE: case NODE_DO: case NODE_FOR: case NODE_FORIN:
    case NODE_LABEL: case NODE_BREAK: case NODE_CONTINUE: case NODE_NAMESPACE: case NODE_USENS: case NODE_THROW:
      sc->ok = 0;
      return 1;
    case NODE_IDENT:
      if (string_equal_cstr(n->as.ident.name, "arguments")) { sc->ok = 0; }
      return 0;
    case NODE_ASSIGN: case NODE_UPDATE: {
      Node *t = n->type == NODE_ASSIGN ? n->as.assign.target : n->as.unary.operand;
      if (t->type == NODE_IDENT) {
        for (i = 0; i < ps->count; i++) { if (string_equal(ps->items[i]->as.param.name, t->as.ident.name)) { sc->ok = 0; } }
      }
      return 0;
    }
    default:
      return 0;
  }
}

/* A constructor with nothing before its body (no base class constructor, no initial values of fields) can be written at the new. */
static int cg_ctor_inlinable(Codegen *cg, Type *ct, int fi) {
  ClassInfo *ci = ct->info;
  Node *decl = cg_func_decl(cg, fi);
  int i;
  if (!decl || !decl->as.function.body || !cg_inlinable(decl) || cg_has_explicit_super(decl)) { return 0; }
  if (ci->super && !string_equal_cstr(ci->super->name, "Object")) { return 0; }
  for (i = 0; i < ci->field_count; i++) {
    if (!(ci->fields[i].flags & MOD_STATIC) && ci->fields[i].init) { return 0; }
  }
  return 1;
}

static int cg_inlinable(Node *decl) {
  if (!decl || decl->type != NODE_FUNCTION || !decl->as.function.body) { return 0; }
  if (!decl->inl) {
    InlineScan sc;
    int i, ok = 1;
    NodeList *ps = &decl->as.function.params;
    sc.ok = 1;
    sc.size = 0;
    sc.decl = decl;
    if (decl->as.function.flags & (MOD_NATIVE | MOD_GET | MOD_SET) && 0) { ok = 0; }
    for (i = 0; i < ps->count; i++) { if (ps->items[i]->as.param.rest) { ok = 0; } }
    ast_walk(decl->as.function.body, cb_inline_scan, &sc);
    decl->inl = ok && sc.ok && sc.size <= 60 ? 1 : 2;
    decl->inl_size = sc.size;
  }
  return decl->inl == 1;
}

static int cg_inline_active(Codegen *cg, Node *decl) {
  CGInline *c;
  for (c = cg->inl; c; c = c->up) { if (c->decl == decl) { return 1; } }
  return 0;
}

/* An argument that is a local variable, handed to a parameter that the body only reads, can be the parameter itself: nothing is copied.
** That needs the value to need no conversion and no argument to assign the variable. */
static int cg_no_coerce(Type *at, Type *pt) {
  if (!at || !pt) { return 0; }
  if (at == pt) { return 1; }
  if (pt->kind == TYPE_NUMBER && (at->kind == TYPE_NUMBER || at->kind == TYPE_INT || at->kind == TYPE_UINT)) { return 1; }
  if (pt->kind == at->kind && (pt->kind == TYPE_INT || pt->kind == TYPE_UINT)) { return 1; }
  if (pt->kind == TYPE_CLASS && at->kind == TYPE_CLASS && at->info && pt->info && class_is_a(at, pt)) { return 1; }
  return 0;
}

/* Whether any of the arguments assigns the variable of that name. */
static int cg_args_write(NodeList *args, String name) {
  int i;
  String probe = name;
  for (i = 0; i < args->count; i++) { ast_walk(args->items[i], cb_count_writes, &probe); }
  return probe.size == 0;
}

/* The wasm local of a variable that an inlined body may use in place of a copy, or -1. */
static int cg_alias_of(Codegen *cg, Node *a, NodeList *args) {
  CGLocal *l;
  if (!a || a->type != NODE_IDENT) { return -1; }
  l = cg_local(cg, a->as.ident.name);
  if (!l || l->is_cell || l->narrow || cg_args_write(args, a->as.ident.name)) { return -1; }
  return l->index;
}

/* Writes the body of `decl` here. The receiver (when the function has one) is on the stack, or taken from `recv`, or is this when both
** are absent. The arguments are the nodes of `args`, or already on the stack when `args` is NULL. Returns 0 when the function was not
** inlined (nothing emitted), 1 when it was and returns nothing, else the wasm type of the result that is left on the stack. */
static int cg_inline(Codegen *cg, Type *owner, Node *decl, int recv_on_stack, Node *recv, NodeList *args) {
  NodeList *ps = &decl->as.function.params;
  CGInline ic;
  int is_static = (decl->as.function.flags & MOD_STATIC) || !owner || decl->is_closure;
  int saved_nlocals = cg->nlocals, i;
  int this_local = -1;
  int plocal[16], alias[16], pnarrow[16];
  int alias_this = -1, need_null = 0;
  int void_ret = cg_ret_is_void(decl), direct;
  unsigned char rwt = void_ret ? WASM_I32 : wasm_type_of(decl->is_closure ? (Type*) decl->rtype : (Type*) decl->stype);
  Type *saved_self = cg->self;
  int saved_release = cg->release_from;
  CGScr saved_scr;
  Node *saved_body = cg->fn_body, *saved_top = cg->top_stmt;
  if (!cg_inlinable(decl) || cg->inline_depth >= 4 || cg_inline_active(cg, decl) || ps->count > 16) { return 0; }
  if (cg->inline_used + decl->inl_size > 1500 || cg->inline_sites >= 100) { return 0; }
  cg->inline_used += decl->inl_size;
  cg->inline_sites++;
  if (args) {
    if (args->count > ps->count) { return 0; }
    for (i = args->count; i < ps->count; i++) { if (!ps->items[i]->as.param.value) { return 0; } }
  }
  for (i = 0; i < 16; i++) { alias[i] = -1; pnarrow[i] = i < ps->count && cg_is_intt((Type*) ps->items[i]->stype); }
  if (args) {
    for (i = 0; i < ps->count && i < args->count; i++) {
      Node *an = args->items[i];
      Type *pt = (Type*) ps->items[i]->stype;
      CGLocal *cl = an->type == NODE_IDENT ? cg_local(cg, an->as.ident.name) : NULL;
      if (pnarrow[i]) {
        /* an int variable handed to an int parameter that is only read: the parameter is the variable */
        if (cl && cl->narrow && !cl->is_cell && cl->type->kind == pt->kind && !cg_args_write(args, an->as.ident.name)) { alias[i] = cl->index; }
      } else {
        int l = cg_alias_of(cg, an, args);
        if (l >= 0 && cg_no_coerce((Type*) an->stype, pt) && cl->wtype == wasm_type_of(pt)) { alias[i] = l; }
      }
    }
    if (!is_static && !recv_on_stack) {
      if (!recv || recv->type == NODE_THIS) { CGLocal *t = cg_local(cg, GetStr("this")); if (t && !t->is_cell) { alias_this = t->index; } }
      else if (recv->type == NODE_IDENT) {
        CGLocal *t = cg_local(cg, recv->as.ident.name);
        if (t && !t->is_cell && t->wtype == WASM_I32 && !cg_args_write(args, recv->as.ident.name)) { alias_this = t->index; if (cg_needs_null_check(cg, recv)) { need_null = 1; } }
      }
    }
  }
  for (i = 0; i < ps->count; i++) {
    plocal[i] = alias[i] >= 0 ? alias[i] : wasm_add_local(cg->cur, pnarrow[i] ? WASM_I32 : wasm_type_of((Type*) ps->items[i]->stype)) + cg->nparams;
  }
  if (!is_static) { this_local = alias_this >= 0 ? alias_this : wasm_add_local(cg->cur, WASM_I32) + cg->nparams; }
  if (need_null) {
    cg_get(cg, alias_this);
    cg_null_check(cg);
    cg_op(cg, 0x1A);
  }
  if (!args) {
    /* the values are on the stack, the last one on top, the receiver below them */
    for (i = ps->count - 1; i >= 0; i--) {
      if (pnarrow[i]) { cg_toint32(cg); }
      cg_set(cg, plocal[i]);
    }
    if (!is_static) { cg_set(cg, this_local); }
  } else {
    if (!is_static && alias_this < 0) {
      if (recv_on_stack) { cg_set(cg, this_local); }
      else if (recv) { cg_expr(cg, recv); if (cg_needs_null_check(cg, recv)) { cg_null_check(cg); } cg_set(cg, this_local); }
      else {
        CGLocal *t = cg_local(cg, GetStr("this"));
        if (t) { cg_get(cg, t->index); } else { cg_i32(cg, 0); }
        cg_set(cg, this_local);
      }
    }
    for (i = 0; i < ps->count; i++) {
      Node *p = ps->items[i];
      Type *pt = (Type*) p->stype;
      if (alias[i] >= 0) { continue; }
      if (i < args->count && pnarrow[i] && cg_is_numeric_t((Type*) args->items[i]->stype)) {
        cg_expr_i(cg, args->items[i]);
      } else if (i < args->count) {
        cg_expr(cg, args->items[i]);
        if (pt) { cg_coerce_to(cg, (Type*) args->items[i]->stype, pt); }
        if (pnarrow[i]) { cg_toint32(cg); }
      } else {
        cg_expr(cg, p->as.param.value);
        if (pt && p->as.param.value->stype) { cg_coerce_to(cg, (Type*) p->as.param.value->stype, pt); }
        if (pnarrow[i]) { cg_toint32(cg); }
      }
      cg_set(cg, plocal[i]);
    }
  }
  memset(&ic, 0, sizeof ic);
  ic.up = cg->inl;
  ic.decl = decl;
  ic.ret = decl->is_closure ? (Type*) decl->rtype : (Type*) decl->stype;
  ic.is_void = void_ret;
  direct = !void_ret && !is_ref_type(ic.ret) && decl->as.function.body->type == NODE_BLOCK &&
           decl->as.function.body->as.block.stmts.count == 1 && decl->as.function.body->as.block.stmts.items[0]->type == NODE_RETURN &&
           decl->as.function.body->as.block.stmts.items[0]->as.ret.value;
  ic.result = void_ret || direct ? -1 : wasm_add_local(cg->cur, rwt) + cg->nparams;
  ic.tmp_base = cg->ntmp;
  ic.local_base = decl->is_closure ? (cg->inl ? cg->inl->local_base : 0) : saved_nlocals;
  if (!void_ret && !direct) {
    /* a body that ends with a return gives the result on every way out: no starting value is needed */
    Node *body = decl->as.function.body;
    int last_returns = body->type == NODE_BLOCK && body->as.block.stmts.count &&
      body->as.block.stmts.items[body->as.block.stmts.count - 1]->type == NODE_RETURN &&
      body->as.block.stmts.items[body->as.block.stmts.count - 1]->as.ret.value;
    if (!last_returns) { if (rwt == WASM_F64) { cg_f64(cg, 0); } else { cg_i32(cg, 0); } cg_set(cg, ic.result); }
  }
  if (!is_static) { cg_add_local_at(cg, GetStr("this"), WASM_I32, 0, NULL, this_local); }
  for (i = 0; i < ps->count; i++) {
    Type *pt = (Type*) ps->items[i]->stype;
    cg_add_local_at(cg, ps->items[i]->as.param.name, wasm_type_of(pt), 0, pt, plocal[i]);
    if (pnarrow[i]) {
      cg->locals[cg->nlocals - 1].narrow = 1;
      cg->locals[cg->nlocals - 1].is_uint = pt->kind == TYPE_UINT;
    }
  }
  ic.first_local = cg->nparams + cg->cur->nlocals;
  cg->self = owner;
  cg->release_from = ic.first_local;
  cg->inl = &ic;
  saved_scr = cg->scr;
  cg->scr = cg->inl_scr[cg->inline_depth];
  cg->inline_depth++;
  if (direct) {
    Node *rv = decl->as.function.body->as.block.stmts.items[0]->as.ret.value;
    cg->fn_body = decl->as.function.body;
    cg_expr(cg, rv);
    if (ic.ret) { cg_coerce_to(cg, (Type*) rv->stype, ic.ret); }
    cg_flush_from(cg, ic.tmp_base, 1);
    cg->ntmp = ic.tmp_base;
    cg->fn_body = saved_body;
    cg->top_stmt = saved_top;
    cg->inline_depth--;
    cg->inl_scr[cg->inline_depth] = cg->scr;
    cg->scr = saved_scr;
    cg->inl = ic.up;
    cg->self = saved_self;
    cg->release_from = saved_release;
    cg->nlocals = saved_nlocals;
    cg->check_pos = -1;
    return rwt;
  }
  cg_block_begin(cg, 0);
  ic.label = cg->nlabels - 1;
  {
    int declared = cg->nlocals;
    cg_collect(cg, decl->as.function.body);
    cg_narrow_locals(cg, declared);
    /* the locals start as they do in a call, also when the body runs again in a loop */
    for (i = declared; i < cg->nlocals; i++) {
      if (cg->locals[i].wtype == WASM_F64 && !cg->locals[i].narrow) { cg_f64(cg, 0); } else { cg_i32(cg, 0); }
      cg_set(cg, cg->locals[i].index);
    }
  }
  cg->fn_body = decl->as.function.body;
  cg_stmt(cg, decl->as.function.body);
  cg->fn_body = saved_body;
  cg->top_stmt = saved_top;
  cg_release_locals(cg, ic.first_local);
  cg_block_end(cg);
  cg->inline_depth--;
  cg->inl_scr[cg->inline_depth] = cg->scr;
  cg->scr = saved_scr;
  cg->inl = ic.up;
  cg->self = saved_self;
  cg->release_from = saved_release;
  cg->nlocals = saved_nlocals;
  cg->check_pos = -1;
  if (void_ret) { return 1; }
  cg_get(cg, ic.result);
  return rwt;
}

/* Whether a function that is called straight (the call goes to this one whatever the class of the receiver) is the only one of its name. */
static int cg_decl_overridden(Codegen *cg, Type *owner, Node *decl) {
  int k;
  for (k = 0; k < cg->nfuncs; k++) {
    Type *o = cg->funcs[k].owner;
    Node *d = cg->funcs[k].decl;
    if (!o || o == owner || !o->info || d == decl) { continue; }
    if ((d->as.function.flags & MOD_STATIC) || !string_equal(cg->funcs[k].name, decl->as.function.name)) { continue; }
    if ((d->as.function.flags & (MOD_GET | MOD_SET)) != (decl->as.function.flags & (MOD_GET | MOD_SET))) { continue; }
    if (class_is_a(o, owner)) { return 1; }
  }
  return 0;
}

/* The function with this wasm index, to be called with its receiver and arguments on the stack: written here when small. */
static int cg_try_inline_stack(Codegen *cg, int fi) {
  int k;
  for (k = 0; k < cg->nfuncs; k++) {
    if (cg->funcs[k].index == fi) {
      Type *o = cg->funcs[k].owner;
      Node *d = cg->funcs[k].decl;
      int has_this = o && !(d->as.function.flags & MOD_STATIC);
      if (!d || !d->as.function.body || (o && string_equal(d->as.function.name, o->name))) { return 0; }
      if (has_this && (o->value_of || o->info->is_interface || cg_decl_overridden(cg, o, d))) { return 0; }
      return cg_inline(cg, o, d, has_this, NULL, NULL);
    }
  }
  return 0;
}

static unsigned char cg_dyn_call(Codegen *cg, Node *obj, NodeList *args, Method *m) {
  unsigned char params[WASM_PARAMS_MAX];
  int np;
  int ti;
  int has_result = 0;
  unsigned char result = 0;
  np = cg_fn_sig(m->decl, WASM_I32, params, &has_result, &result);
  ti = cg_sig(cg, params, np, has_result, result);
  if (!cg->no_devirt && !(m->flags & (MOD_GET | MOD_SET)) && !cg_overridden(cg, m) && cg_inlinable(m->decl) &&
      !(m->owner && (m->owner->value_of || m->owner->info->is_interface)) && !string_equal(m->decl->as.function.name, m->owner->name)) {
    int inl = cg_inline(cg, m->owner, m->decl, 0, obj, args);
    if (inl) {
      if (inl == 1) { cg_i32(cg, 0); inl = WASM_I32; }
      cg->check_pos = (int) cg->cur->code.len;
      return (unsigned char) inl;
    }
  }
  if (obj) {
    cg_expr(cg, obj);
    if (cg_needs_null_check(cg, obj)) { cg_null_check(cg); }
  }
  else {
    CGLocal *t = cg_local(cg, GetStr("this"));
    if (t) { cg_get(cg, t->index); } else { cg_i32(cg, 0); }
  }
  if (!cg->no_devirt && !(m->flags & (MOD_GET | MOD_SET)) && !cg_overridden(cg, m) && cg_func_index(cg, m->owner, m->name) >= 0) {
    /* nothing overrides it: a direct call */
    cg_emit_args(cg, args, m->decl);
    {
      int inl = cg_try_inline_stack(cg, cg_func_index(cg, m->owner, m->name));
      if (inl) {
        if (inl == 1) { cg_i32(cg, 0); inl = WASM_I32; }
        cg->check_pos = (int) cg->cur->code.len;
        return (unsigned char) inl;
      }
    }
    cg_call(cg, cg_func_index(cg, m->owner, m->name));
    if (cg_is_leaf(m->decl)) { cg->check_pos = (int) cg->cur->code.len + (has_result ? 0 : 2); }
    if (has_result) { return result; }
    cg_i32(cg, 0);
    return WASM_I32;
  }
  {
    /* Fresh locals: argument expressions may contain virtual calls too. */
    int recv = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
    int target = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
    cg_tee(cg, recv);
    cg_load(cg, 0x28, 8, 2);
    cg_i32(cg, m->slot);
    cg_op(cg, 0x6A);
    cg_set(cg, target);
    cg_get(cg, recv);
    cg_emit_args(cg, args, m->decl);
    cg_get(cg, target);
  }
  cg_op(cg, 0x11);
  wasm_buf_leb(&cg->cur->code, (uint32_t) ti);
  wasm_buf_leb(&cg->cur->code, 0);
  if (has_result) { return result; }
  cg_i32(cg, 0);
  return WASM_I32;
}

