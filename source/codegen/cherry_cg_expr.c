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

/* Calls an instance getter/setter through the vtable of the object in recv_local;
** `this` and the arguments are already on the stack. */
/* Whether some class overrides the method: a call to one that nobody overrides goes straight to the function, the whole program is known. */
static int cg_overridden(Codegen *cg, Method *m) {
  int k;
  if (!m->decl || !m->decl->as.function.body || !m->owner || m->owner->info->is_interface) { return 1; }
  for (k = 0; k < cg->nfuncs; k++) {
    Type *o = cg->funcs[k].owner;
    Node *d = cg->funcs[k].decl;
    if (!o || o == m->owner || !o->info || d == m->decl) { continue; }
    if ((d->as.function.flags & MOD_STATIC) || !string_equal(cg->funcs[k].name, m->name)) { continue; }
    if ((d->as.function.flags & (MOD_GET | MOD_SET)) != (m->flags & (MOD_GET | MOD_SET))) { continue; }
    if (class_is_a(o, m->owner)) { return 1; }
  }
  return 0;
}

static void cg_accessor_vcall(Codegen *cg, Method *m, int recv_local) {
  unsigned char params[WASM_PARAMS_MAX];
  int np = 1, i, ti;
  int has_result = 0;
  unsigned char result = 0;
  if ((m->flags & MOD_STATIC) || m->slot < 0 || !m->decl || (m->owner && m->owner->value_of)) { cg_call(cg, m->func_index); return; }
  if (m->func_index >= 0 && !cg_overridden(cg, m)) { if (!cg_try_inline_stack(cg, m->func_index)) { cg_call(cg, m->func_index); } return; }
  np = cg_fn_sig(m->decl, WASM_I32, params, &has_result, &result);
  ti = cg_sig(cg, params, np, has_result, result);
  cg_get(cg, recv_local);
  cg_load(cg, 0x28, 8, 2);
  cg_i32(cg, m->slot);
  cg_op(cg, 0x6A);
  cg_op(cg, 0x11);
  wasm_buf_leb(&cg->cur->code, (uint32_t) ti);
  wasm_buf_leb(&cg->cur->code, 0);
}

static Field* cg_find_gvar(Codegen *cg, String name) {
  int i;
  for (i = cg->ngvars - 1; i >= 0; i--) {
    if (string_equal(cg->gvars[i].name, name)) { return cg->gvars[i].field; }
  }
  return NULL;
}

/* Before a computed value (in local `tmp`) is stored into a field of the object in obj_tmp: keeps it alive and lets go of the old one. */
static void cg_replace_ref(Codegen *cg, Type *ft, int tmp, int offset) {
  if (!is_ref_type(ft)) { return; }
  cg_get(cg, tmp);
  cg_call(cg, cg->import_retain);
  cg_op(cg, 0x1A);
  cg_get(cg, SCR(cg, obj_tmp, WASM_I32));
  cg_field_load(cg, ft, offset);
  cg_release_value(cg, ft);
}

/* A value stored into a `*` field is boxed, and one that is `*` is unboxed when the field has a type. */
static void cg_coerce_into_any(Codegen *cg, Type *from, Type *to) {
  if (!to || !from) { return; }
  if ((to->kind == TYPE_ANY) != (from->kind == TYPE_ANY)) { cg_coerce_to(cg, from, to); }
}

static int cg_inline(Codegen *cg, Type *owner, Node *decl, int recv_on_stack, Node *recv, NodeList *args);
static int cg_decl_overridden(Codegen *cg, Type *owner, Node *decl);
static int cg_ctor_inlinable(Codegen *cg, Type *ct, int fi);
static int cg_has_explicit_super(Node *fn);
static int cg_inlinable(Node *decl);
static unsigned char cg_expr_raw(Codegen *cg, Node *n);
static int cg_numeric_target(Type *t) { return t && (t->kind == TYPE_NUMBER || t->kind == TYPE_INT || t->kind == TYPE_UINT); }

/* `a[i]` on an Array where the value is wanted as a number: the slot is read without a box or a reference. */
static int cg_array_num(Codegen *cg, Node *n) {
  Type *ot;
  Method *m;
  int fi;
  if (n->type != NODE_INDEX) { return 0; }
  ot = (Type*) n->as.index.obj->stype;
  if (!ot || ot->kind != TYPE_CLASS || !string_equal_cstr(ot->name, "Array")) { return 0; }
  m = class_find_method(ot, GetStr("__getNum"));
  fi = cg_func_index(cg, ot, GetStr("__getNum"));
  if (!m || fi < 0) { return 0; }
  cg_expr(cg, n->as.index.obj);
  if (cg_is_numeric_t((Type*) n->as.index.index->stype)) {
    cg_expr_i(cg, n->as.index.index);
    cg_cvt_i32(cg, 0);
  } else {
    cg_expr(cg, n->as.index.index);
    cg_coerce_to(cg, (Type*) n->as.index.index->stype, (Type*) m->decl->as.function.params.items[0]->stype);
  }
  cg_call_typed(cg, fi, m->type);
  return 1;
}

/* A `for (...; i < n; i++)` whose body leaves i alone: i is below n, so i + 1 is still an int and needs no wrapping. */
static int cg_counter_step(Codegen *cg, Node *f) {
  Node *c = f->as.for_.cond, *u = f->as.for_.update;
  CGLocal *l;
  Type *lt, *rt;
  if (!c || !u || c->type != NODE_BINARY || c->as.binary.op != TOK_LT || u->type != NODE_UPDATE || u->as.unary.op != TOK_INC) { return 0; }
  if (c->as.binary.left->type != NODE_IDENT || u->as.unary.operand->type != NODE_IDENT) { return 0; }
  if (!string_equal(c->as.binary.left->as.ident.name, u->as.unary.operand->as.ident.name)) { return 0; }
  l = cg_local(cg, c->as.binary.left->as.ident.name);
  lt = l ? l->type : NULL;
  rt = (Type*) c->as.binary.right->stype;
  if (!l || l->is_cell || !lt || !rt || (lt->kind != TYPE_INT && lt->kind != TYPE_UINT)) { return 0; }
  if (c->as.binary.right->type == NODE_NUMBER) {
    double v = c->as.binary.right->as.number.value;
    if (v > (lt->kind == TYPE_INT ? 2147483647.0 : 4294967295.0)) { return 0; }
  } else if (lt->kind != rt->kind) { return 0; }
  return cg_assigned_once(f->as.for_.body, l->name);
}

static unsigned char cg_expr(Codegen *cg, Node *n) {
  unsigned char wt = cg_expr_raw(cg, n);
  if ((n->type == NODE_CALL || n->type == NODE_NEW) && (int) cg->cur->code.len != cg->check_pos) { cg_exc_check(cg); }
  if (wt == WASM_I32 && n->stype) {
    switch (n->type) {
      case NODE_NEW: case NODE_CALL: case NODE_ARRAY: case NODE_OBJECT:
        if (n == cg->skip_note) { cg->skip_note = NULL; cg->skipped = 1; } else { cg_note(cg, (Type*) n->stype); }
        break;
      default: break;
    }
  }
  return wt;
}

/* The wasm local that holds the value of `obj` when that is just a local variable (or this) that nothing in `n` can change, else -1. */
static int cg_stable_local(Codegen *cg, Node *obj, Node *n) {
  CGLocal *l;
  if (!obj) { l = cg_local(cg, GetStr("this")); return l && !l->is_cell ? l->index : -1; }
  if (obj->type == NODE_THIS) { l = cg_local(cg, GetStr("this")); return l && !l->is_cell ? l->index : -1; }
  if (obj->type == NODE_IDENT) {
    l = cg_local(cg, obj->as.ident.name);
    if (l && !l->is_cell && l->wtype == WASM_I32 && cg_expr_pure(n->as.assign.value)) { return l->index; }
  }
  return -1;
}

/* obj.field = value, obj.field op= value for a number or a boolean field: the object is read once and the value goes straight to the store. */
static unsigned char cg_assign_plain_field(Codegen *cg, Node *n, Node *obj, Field *f, int compound, TokenType bop) {
  int objl = cg_stable_local(cg, obj, n);
  unsigned char ft = wasm_type_of(f->type), wt;
  int discard = cg->discard == n;
  int tmp = ft == WASM_F64 ? SCR(cg, scratch_f, WASM_F64) : SCR(cg, scratch2, WASM_I32);
  if (objl < 0) {
    if (obj) { cg_expr(cg, obj); if (cg_needs_null_check(cg, obj)) { cg_null_check(cg); } } else { cg_i32(cg, 0); }
    cg_set(cg, SCR(cg, obj_tmp, WASM_I32));
    objl = SCR(cg, obj_tmp, WASM_I32);
  } else if (obj && obj->type != NODE_THIS && cg_needs_null_check(cg, obj)) {
    cg_get(cg, objl);
    cg_null_check(cg);
    cg_op(cg, 0x1A);
  }
  cg_get(cg, objl);
  if (compound) { cg_get(cg, objl); cg_field_load(cg, f->type, 12 + f->offset); }
  wt = cg_expr(cg, n->as.assign.value);
  cg_combine(cg, f->type, (Type*) n->as.assign.value->stype, bop, wt, compound);
  if (discard) {
    cg_field_store(cg, f->type, 12 + f->offset);
    if (ft == WASM_F64) { cg_f64(cg, 0); } else { cg_i32(cg, 0); }
  } else {
    cg_tee(cg, tmp);
    cg_field_store(cg, f->type, 12 + f->offset);
    cg_get(cg, tmp);
  }
  return ft;
}

static unsigned char cg_expr_raw(Codegen *cg, Node *n) {
  if (!n) { return WASM_I32; }
  switch (n->type) {
    case NODE_NUMBER:
      cg_f64(cg, n->as.number.value);
      return WASM_F64;
    case NODE_STRING:
      cg_i32(cg, cg_string(cg, n->as.string.value));
      return WASM_I32;
    case NODE_BOOL:
      cg_i32(cg, n->as.bool_.value ? 1 : 0);
      return WASM_I32;
    case NODE_NULL:
      cg_i32(cg, 0);
      return WASM_I32;
    case NODE_THIS:
    case NODE_SUPER: {
      CGLocal *l = cg_local(cg, GetStr("this"));
      if (l) { cg_get(cg, l->index); }
      else { cg_i32(cg, 0); }
      return WASM_I32;
    }
    case NODE_IDENT: {
      CGLocal *l = cg_local(cg, n->as.ident.name);
      if (l) {
        cg_local_get(cg, l);
        return l->wtype;
      }
      if (cg->self) {
        Field *f = class_find_field(cg->self, n->as.ident.name);
        if (f) {
          CGLocal *t;
          if (f->has_const) {
            if (wasm_type_of(f->type) == WASM_F64) { cg_f64(cg, f->const_value); }
            else { cg_i32(cg, (int) f->const_value); }
            return wasm_type_of(f->type);
          }
          if (f->global_index >= 0) {
            cg_op(cg, 0x23);
            wasm_buf_leb(&cg->cur->code, (uint32_t) f->global_index);
            return wasm_type_of(f->type);
          }
          t = cg_local(cg, GetStr("this"));
          if (t) { cg_get(cg, t->index); }
          else { cg_i32(cg, 0); }
          cg_field_load(cg, f->type, 12 + f->offset);
          return wasm_type_of(f->type);
        }
      }
      {
        Field *gv = cg_find_gvar(cg, n->as.ident.name);
        if (gv) {
          if (gv->has_const) {
            if (wasm_type_of(gv->type) == WASM_F64) { cg_f64(cg, gv->const_value); }
            else { cg_i32(cg, (int) gv->const_value); }
          } else {
            cg_op(cg, 0x23);
            wasm_buf_leb(&cg->cur->code, (uint32_t) gv->global_index);
          }
          return wasm_type_of(gv->type);
        }
      }
      if (string_equal_cstr(n->as.ident.name, "undefined")) { cg_i32(cg, 0); return WASM_I32; }
      if (string_equal_cstr(n->as.ident.name, "NaN")) { cg_f64(cg, 0.0 / 0.0); return WASM_F64; }
      if (string_equal_cstr(n->as.ident.name, "Infinity")) { cg_f64(cg, 1.0 / 0.0); return WASM_F64; }
      if (cg->self) {
        Method *g = class_find_accessor(cg->self, n->as.ident.name, MOD_GET);
        if (g && g->func_index >= 0) {
          CGLocal *t = cg_local(cg, GetStr("this"));
          if (g->flags & MOD_STATIC) { return cg_call_typed(cg, g->func_index, g->type); }
          if (t) { cg_get(cg, t->index); } else { cg_i32(cg, 0); }
          if (t) { cg_accessor_vcall(cg, g, t->index); return wasm_type_of(g->type); }
          return cg_call_typed(cg, g->func_index, g->type);
        }
      }
      {
        Method *fm = cg->self ? class_find_method(cg->self, n->as.ident.name) : NULL;
        int ffi = fm ? cg_func_index(cg, cg->self, n->as.ident.name)
                     : cg_func_index(cg, NULL, n->as.ident.name);
        Node *fd = ffi >= 0 ? cg_func_decl(cg, ffi) : NULL;
        if (fd) {
          CGLocal *tl = cg_local(cg, GetStr("this"));
          int bound = fm && !(fm->flags & MOD_STATIC) && tl;
          return cg_thunk_value(cg, ffi, fm ? cg->self : NULL, fd, bound ? tl->index : -1);
        }
      }
      cg_error_name(cg, n, "undefined identifier", n->as.ident.name);
      cg_i32(cg, 0);
      return WASM_I32;
    }
    case NODE_ASSIGN: {
      Node *target = n->as.assign.target;
      int compound = n->as.assign.op != TOK_ASSIGN;
      TokenType bop = cg_compound_op(n->as.assign.op);
      unsigned char wt;
      if (target->type == NODE_MEMBER && cg_is_class_ref(cg, target->as.member.obj)) {
        Type *ot = (Type*) target->as.member.obj->stype;
        Field *sf = class_find_field(ot, target->as.member.name);
        Method *ss = class_find_accessor(ot, target->as.member.name, MOD_SET);
        if (!sf && ss && (ss->flags & MOD_STATIC) && ss->func_index >= 0) {
          Type *pt = (Type*) ss->decl->as.function.params.items[0]->stype;
          int tmp = wasm_type_of(pt) == WASM_F64 ? SCR(cg, scratch_f, WASM_F64) : SCR(cg, scratch2, WASM_I32);
          if (compound) {
            Method *sg = class_find_accessor(ot, target->as.member.name, MOD_GET);
            if (sg && sg->func_index >= 0) { cg_call_typed(cg, sg->func_index, sg->type); }
          }
          wt = cg_expr(cg, n->as.assign.value);
          cg_combine(cg, pt, (Type*) n->as.assign.value->stype, bop, wt, compound);
          cg_tee(cg, tmp);
          cg_call(cg, ss->func_index);
          cg_get(cg, tmp);
          return wasm_type_of(pt);
        }
        if (sf && sf->global_index >= 0) {
          int tmp = wasm_type_of(sf->type) == WASM_F64 ? SCR(cg, scratch_f, WASM_F64) : SCR(cg, scratch2, WASM_I32);
          if (compound) {
            cg_op(cg, 0x23);
            wasm_buf_leb(&cg->cur->code, (uint32_t) sf->global_index);
          }
          wt = cg_expr(cg, n->as.assign.value);
          cg_combine(cg, sf->type, (Type*) n->as.assign.value->stype, bop, wt, compound);
          cg_set(cg, tmp);
          if (is_ref_type(sf->type)) {
            cg_get(cg, tmp);
            cg_call(cg, cg->import_retain);
            cg_op(cg, 0x1A);
            cg_op(cg, 0x23);
            wasm_buf_leb(&cg->cur->code, (uint32_t) sf->global_index);
            cg_release_value(cg, sf->type);
          }
          cg_get(cg, tmp);
          cg_op(cg, 0x24);
          wasm_buf_leb(&cg->cur->code, (uint32_t) sf->global_index);
          cg_get(cg, tmp);
          return wasm_type_of(sf->type);
        }
      }
      if (target->type == NODE_IDENT) {
        CGLocal *l = cg_local(cg, target->as.ident.name);
        if (l && l->narrow && cg_is_numeric_t((Type*) n->as.assign.value->stype) &&
            (!compound || ((bop == TOK_ADD || bop == TOK_SUB) && cg_int_exact(n->as.assign.value)))) {
          if (compound) {
            cg_get(cg, l->index);
            cg_expr_i(cg, n->as.assign.value);
            cg_op(cg, bop == TOK_ADD ? 0x6A : 0x6B);
          } else {
            cg_expr_i(cg, n->as.assign.value);
          }
          cg_tee(cg, l->index);
          cg_cvt_i32(cg, l->is_uint);
          return WASM_F64;
        }
        if (l) {
          Type *lt = (Type*) target->stype;
          if (compound) { cg_local_get(cg, l); }
          if (cg_numeric_target(lt) && n->as.assign.value->stype && ((Type*) n->as.assign.value->stype)->kind == TYPE_ANY && cg_array_num(cg, n->as.assign.value)) {
            cg_combine(cg, lt, &t_number, bop, WASM_F64, compound);
          } else {
            wt = cg_expr(cg, n->as.assign.value);
            cg_combine(cg, lt, (Type*) n->as.assign.value->stype, bop, wt, compound);
          }
          if (is_ref_type(lt)) {
            cg_retain(cg);
            cg_local_get(cg, l);
            cg_release_value(cg, lt);
          }
          cg_local_tee(cg, l);
          return l->wtype;
        }
        if (cg->self) {
          Field *f = class_find_field(cg->self, target->as.ident.name);
          if (f && f->global_index >= 0) {
            int tmp = wasm_type_of(f->type) == WASM_F64 ? SCR(cg, scratch_f, WASM_F64) : SCR(cg, scratch2, WASM_I32);
            if (compound) {
              cg_op(cg, 0x23);
              wasm_buf_leb(&cg->cur->code, (uint32_t) f->global_index);
            }
            wt = cg_expr(cg, n->as.assign.value);
            cg_combine(cg, f->type, (Type*) n->as.assign.value->stype, bop, wt, compound);
            cg_set(cg, tmp);
            if (is_ref_type(f->type)) {
              cg_get(cg, tmp);
              cg_call(cg, cg->import_retain);
              cg_op(cg, 0x1A);
              cg_op(cg, 0x23);
              wasm_buf_leb(&cg->cur->code, (uint32_t) f->global_index);
              cg_release_value(cg, f->type);
            }
            cg_get(cg, tmp);
            cg_op(cg, 0x24);
            wasm_buf_leb(&cg->cur->code, (uint32_t) f->global_index);
            cg_get(cg, tmp);
            return wasm_type_of(f->type);
          }
          if (f && !is_ref_type(f->type) && !(f->flags & MOD_STATIC)) { return cg_assign_plain_field(cg, n, NULL, f, compound, bop); }
          if (f) {
            CGLocal *t = cg_local(cg, GetStr("this"));
            int tmp = wasm_type_of(f->type) == WASM_F64 ? SCR(cg, scratch_f, WASM_F64) : SCR(cg, scratch2, WASM_I32);
            if (t) { cg_get(cg, t->index); } else { cg_i32(cg, 0); }
            cg_set(cg, SCR(cg, obj_tmp, WASM_I32));
            if (!compound && is_ref_type(f->type)) {
              cg_expr(cg, n->as.assign.value);
              cg_coerce_into_any(cg, (Type*) n->as.assign.value->stype, f->type);
              cg_set(cg, SCR(cg, vtmp2, WASM_I32));
            cg_get(cg, SCR(cg, vtmp2, WASM_I32));
            cg_call(cg, cg->import_retain);
            cg_op(cg, 0x1A);
            cg_get(cg, SCR(cg, obj_tmp, WASM_I32));
            cg_field_load(cg, f->type, 12 + f->offset);
            cg_release_value(cg, f->type);
              cg_get(cg, SCR(cg, obj_tmp, WASM_I32));
              cg_get(cg, SCR(cg, vtmp2, WASM_I32));
              cg_field_store(cg, f->type, 12 + f->offset);
              cg_get(cg, SCR(cg, vtmp2, WASM_I32));
              return wasm_type_of(f->type);
            }
            if (compound) { cg_get(cg, SCR(cg, obj_tmp, WASM_I32)); cg_field_load(cg, f->type, 12 + f->offset); }
            wt = cg_expr(cg, n->as.assign.value);
            cg_combine(cg, f->type, (Type*) n->as.assign.value->stype, bop, wt, compound);
            cg_set(cg, tmp);
            cg_replace_ref(cg, f->type, tmp, 12 + f->offset);
            cg_get(cg, SCR(cg, obj_tmp, WASM_I32));
            cg_get(cg, tmp);
            cg_field_store(cg, f->type, 12 + f->offset);
            cg_get(cg, tmp);
            return wasm_type_of(f->type);
          }
        }
        {
          Field *gv = cg_find_gvar(cg, target->as.ident.name);
          if (gv && !gv->has_const) {
            int tmp = wasm_type_of(gv->type) == WASM_F64 ? SCR(cg, scratch_f, WASM_F64) : SCR(cg, scratch2, WASM_I32);
            if (compound) { cg_op(cg, 0x23); wasm_buf_leb(&cg->cur->code, (uint32_t) gv->global_index); }
            wt = cg_expr(cg, n->as.assign.value);
            cg_combine(cg, gv->type, (Type*) n->as.assign.value->stype, bop, wt, compound);
            cg_set(cg, tmp);
            if (is_ref_type(gv->type)) {
              cg_get(cg, tmp);
              cg_retain(cg);
              cg_op(cg, 0x1A);
              cg_op(cg, 0x23);
              wasm_buf_leb(&cg->cur->code, (uint32_t) gv->global_index);
              cg_release_value(cg, gv->type);
            }
            cg_get(cg, tmp);
            cg_op(cg, 0x24);
            wasm_buf_leb(&cg->cur->code, (uint32_t) gv->global_index);
            cg_get(cg, tmp);
            return wasm_type_of(gv->type);
          }
        }
        if (cg->self) {
          Method *st = class_find_accessor(cg->self, target->as.ident.name, MOD_SET);
          Method *gt = compound ? class_find_accessor(cg->self, target->as.ident.name, MOD_GET) : NULL;
          if (st && st->func_index >= 0 && (!compound || (gt && gt->func_index >= 0))) {
            Type *pt = (Type*) st->decl->as.function.params.items[0]->stype;
            int is_static = (st->flags & MOD_STATIC) != 0;
            CGLocal *t = is_static ? NULL : cg_local(cg, GetStr("this"));
            int tmp = wasm_type_of(pt) == WASM_F64 ? SCR(cg, scratch_f, WASM_F64) : SCR(cg, scratch2, WASM_I32);
            if (t) { cg_get(cg, t->index); } else if (!is_static) { cg_i32(cg, 0); }
            if (compound) {
              if (t) { cg_get(cg, t->index); } else if (!is_static) { cg_i32(cg, 0); }
              if (t) { cg_accessor_vcall(cg, gt, t->index); } else { cg_call_typed(cg, gt->func_index, gt->type); }
            }
            wt = cg_expr(cg, n->as.assign.value);
            cg_combine(cg, pt, (Type*) n->as.assign.value->stype, bop, wt, compound);
            cg_tee(cg, tmp);
            if (t) { cg_accessor_vcall(cg, st, t->index); } else { cg_call(cg, st->func_index); }
            cg_get(cg, tmp);
            return wasm_type_of(pt);
          }
        }
        cg_error(cg, n, "assignment to unresolved identifier");
        cg_i32(cg, 0);
        return WASM_I32;
      }
      if (target->type == NODE_MEMBER && target->as.member.obj->stype &&
          (((Type*) target->as.member.obj->stype)->kind == TYPE_ANY ||
           (((Type*) target->as.member.obj->stype)->kind == TYPE_CLASS &&
            !class_find_field((Type*) target->as.member.obj->stype, target->as.member.name) &&
            !class_find_accessor((Type*) target->as.member.obj->stype, target->as.member.name, MOD_SET) &&
            ((Type*) target->as.member.obj->stype)->info && ((Type*) target->as.member.obj->stype)->info->dynamic))) {
        /* Property write on an untyped or dynamic value: by name at run time. */
        int di = cg_dyn_fn(cg, target->as.member.name, "__dynSetName");
        Type *vt = (Type*) n->as.assign.value->stype;
        int vl = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
        int recv = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
        Type *eff = (vt && vt->kind == TYPE_STRING && bop == TOK_ADD) ? &t_string : &t_number;
        unsigned char rw = compound ? wasm_type_of(eff) : WASM_I32;
        int res = wasm_add_local(cg->cur, rw) + cg->nparams;
        cg_expr(cg, target->as.member.obj);
        cg_set(cg, recv);
        cg_get(cg, recv);
        cg_i32(cg, cg_string(cg, cg_dyn_key(target->as.member.name)));
        if (compound) {
          int mi = cg_dyn_fn(cg, target->as.member.name, "__dynMember");
          cg_get(cg, recv);
          cg_i32(cg, cg_string(cg, cg_dyn_key(target->as.member.name)));
          cg_call(cg, mi);
          cg_note(cg, &t_any);
          cg_coerce_to(cg, &t_any, eff);
          wt = cg_expr(cg, n->as.assign.value);
          cg_combine(cg, eff, vt, bop, wt, 1);
          cg_tee(cg, res);
          cg_coerce_to(cg, eff, &t_any);
        } else {
          cg_expr(cg, n->as.assign.value);
          if (vt && vt->kind != TYPE_ANY) { cg_coerce_to(cg, vt, &t_any); }
        }
        cg_tee(cg, vl);
        cg_call(cg, di);
        cg_exc_check(cg);
        if (compound) { cg_get(cg, res); return rw; }
        cg_get(cg, vl);
        return WASM_I32;
      }
      if (target->type == NODE_MEMBER && !compound && target->as.member.obj->stype &&
          ((Type*) target->as.member.obj->stype)->kind == TYPE_CLASS &&
          class_find_field((Type*) target->as.member.obj->stype, target->as.member.name) &&
          class_find_method((Type*) target->as.member.obj->stype,
            string_concat(GetStr("__set_"), target->as.member.name))) {
        /* A field with a __set_<name> method in its class: the write goes through it (Array.length). */
        Type *at = (Type*) target->as.member.obj->stype;
        int rz = cg_func_index(cg, at, string_concat(GetStr("__set_"), target->as.member.name));
        int vl = wasm_add_local(cg->cur, WASM_F64) + cg->nparams;
        cg_expr(cg, target->as.member.obj);
        wt = cg_expr(cg, n->as.assign.value);
        cg_convert(cg, wt, WASM_F64);
        cg_tee(cg, vl);
        cg_call(cg, rz);
        cg_get(cg, vl);
        return WASM_F64;
      }
      if (target->type == NODE_MEMBER) {
        Type *ot = (Type*) target->as.member.obj->stype;
        Field *f = class_find_field(ot, target->as.member.name);
        int tmp;
        if (!f) {
          Method *s = class_find_accessor(ot, target->as.member.name, MOD_SET);
          if (s && s->func_index >= 0) {
            tmp = wasm_type_of(s->decl->as.function.params.items[0]->stype) == WASM_F64
              ? SCR(cg, scratch_f, WASM_F64) : SCR(cg, scratch2, WASM_I32);
            if (compound) {
              Method *g = class_find_accessor(ot, target->as.member.name, MOD_GET);
              if (g && g->func_index >= 0) {
                Type *pt = (Type*) s->decl->as.function.params.items[0]->stype;
                int recv = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
                cg_expr(cg, target->as.member.obj);
                cg_set(cg, recv);
                cg_get(cg, recv);
                cg_get(cg, recv);
                cg_accessor_vcall(cg, g, recv);
                wt = cg_expr(cg, n->as.assign.value);
                cg_combine(cg, pt, (Type*) n->as.assign.value->stype, bop, wt, 1);
                cg_tee(cg, tmp);
                cg_accessor_vcall(cg, s, recv);
                cg_get(cg, tmp);
                return wasm_type_of(pt);
              }
            }
            {
              int recv = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
              Type *pt = (Type*) s->decl->as.function.params.items[0]->stype;
              wt = cg_expr(cg, n->as.assign.value);
              if (pt && n->as.assign.value->stype) {
                cg_coerce_to(cg, (Type*) n->as.assign.value->stype, pt);
                wt = wasm_type_of(pt);
              }
              cg_set(cg, tmp);
              cg_expr(cg, target->as.member.obj);
              cg_tee(cg, recv);
              cg_get(cg, tmp);
              if (target->as.member.obj->type == NODE_SUPER) { cg_call(cg, s->func_index); }
              else { cg_accessor_vcall(cg, s, recv); }
              cg_get(cg, tmp);
            }
            return wt;
          }
          cg_error_name(cg, n, "cannot assign to unknown property", target->as.member.name);
          cg_i32(cg, 0);
          return WASM_I32;
        }
        if (!compound && is_ref_type(f->type)) {
          cg_expr(cg, target->as.member.obj);
          cg_set(cg, SCR(cg, obj_tmp, WASM_I32));
          cg_expr(cg, n->as.assign.value);
          cg_coerce_into_any(cg, (Type*) n->as.assign.value->stype, f->type);
          cg_set(cg, SCR(cg, scratch2, WASM_I32));
          cg_get(cg, SCR(cg, scratch2, WASM_I32));
          cg_call(cg, cg->import_retain);
          cg_op(cg, 0x1A);
          cg_get(cg, SCR(cg, obj_tmp, WASM_I32));
          cg_field_load(cg, f->type, 12 + f->offset);
          cg_release_value(cg, f->type);
          cg_get(cg, SCR(cg, obj_tmp, WASM_I32));
          cg_get(cg, SCR(cg, scratch2, WASM_I32));
          cg_field_store(cg, f->type, 12 + f->offset);
          cg_get(cg, SCR(cg, scratch2, WASM_I32));
          return wasm_type_of(f->type);
        }
        if (!is_ref_type(f->type) && !(f->flags & MOD_STATIC) && target->as.member.obj->type != NODE_SUPER) {
          return cg_assign_plain_field(cg, n, target->as.member.obj, f, compound, bop);
        }
        tmp = wasm_type_of(f->type) == WASM_F64 ? SCR(cg, scratch_f, WASM_F64) : SCR(cg, scratch2, WASM_I32);
        cg_expr(cg, target->as.member.obj);
        cg_set(cg, SCR(cg, obj_tmp, WASM_I32));
        if (compound) { cg_get(cg, SCR(cg, obj_tmp, WASM_I32)); cg_field_load(cg, f->type, 12 + f->offset); }
        wt = cg_expr(cg, n->as.assign.value);
        cg_combine(cg, f->type, (Type*) n->as.assign.value->stype, bop, wt, compound);
        cg_set(cg, tmp);
        cg_replace_ref(cg, f->type, tmp, 12 + f->offset);
        cg_get(cg, SCR(cg, obj_tmp, WASM_I32));
        cg_get(cg, tmp);
        cg_field_store(cg, f->type, 12 + f->offset);
        cg_get(cg, tmp);
        return wasm_type_of(f->type);
      }
      if (target->type == NODE_INDEX) {
        Type *ot = (Type*) target->as.index.obj->stype;
        Method *sm = class_find_method(ot, GetStr("__set"));
        int fi = cg_func_index(cg, ot, GetStr("__set"));
        int tmp;
        if (ot && ot->kind == TYPE_CLASS && string_equal_cstr(ot->name, "Array") && n->as.assign.value->stype && types_numeric_kind((Type*) n->as.assign.value->stype)) {
          Method *nm = class_find_method(ot, GetStr("__setNum"));
          int nfi = cg_func_index(cg, ot, GetStr("__setNum"));
          if (nm && nfi >= 0) { sm = nm; fi = nfi; }
        }
        if (ot && (ot->kind == TYPE_ANY || (fi < 0 && ot->kind == TYPE_CLASS && ot->info && ot->info->dynamic))) {
          int di = cg_func_index(cg, NULL, GetStr("__dynSet"));
          Type *it = (Type*) target->as.index.index->stype;
          Type *vt = (Type*) n->as.assign.value->stype;
          int vl = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
          /* a compound write reads the value first, as a property by name does, and works it out as a Number or as text */
          Type *eff = (vt && vt->kind == TYPE_STRING && bop == TOK_ADD) ? &t_string : &t_number;
          unsigned char rw = compound ? wasm_type_of(eff) : WASM_I32;
          int res = wasm_add_local(cg->cur, rw) + cg->nparams;
          int recv = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
          int key = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
          cg_expr(cg, target->as.index.obj);
          cg_set(cg, recv);
          cg_expr(cg, target->as.index.index);
          if (it && it->kind != TYPE_ANY) { cg_coerce_to(cg, it, &t_any); }
          cg_set(cg, key);
          cg_get(cg, recv);
          cg_get(cg, key);
          if (compound) {
            cg_get(cg, recv);
            cg_get(cg, key);
            cg_call(cg, cg_func_index(cg, NULL, GetStr("__dynGet")));
            cg_note(cg, &t_any);
            cg_exc_check(cg);
            cg_coerce_to(cg, &t_any, eff);
            wt = cg_expr(cg, n->as.assign.value);
            cg_combine(cg, eff, vt, bop, wt, 1);
            cg_tee(cg, res);
            cg_coerce_to(cg, eff, &t_any);
          } else {
            cg_expr(cg, n->as.assign.value);
            if (vt && vt->kind != TYPE_ANY) { cg_coerce_to(cg, vt, &t_any); }
          }
          cg_tee(cg, vl);
          cg_call(cg, di);
          cg_exc_check(cg);
          if (compound) { cg_get(cg, res); return rw; }
          cg_get(cg, vl);
          return WASM_I32;
        }
        if (fi < 0) { cg_error(cg, n, "index assignment requires a set method"); cg_i32(cg, 0); return WASM_I32; }
        if (!compound && cg->discard == n && sm && sm->decl && sm->owner && !sm->owner->value_of && sm->owner->info &&
            !sm->owner->info->is_interface && !cg->no_devirt && !(sm->flags & MOD_STATIC) && target->as.index.obj->type != NODE_SUPER &&
            !cg_decl_overridden(cg, sm->owner, sm->decl)) {
          NodeList two = {0};
          int inl;
          nodelist_push(cg->arena, &two, target->as.index.index);
          nodelist_push(cg->arena, &two, n->as.assign.value);
          inl = cg_inline(cg, sm->owner, sm->decl, 0, target->as.index.obj, &two);
          if (inl) {
            if (inl == 1) { cg_i32(cg, 0); }
            cg->check_pos = (int) cg->cur->code.len;
            return inl == 1 ? WASM_I32 : (unsigned char) inl;
          }
        }
        if (compound) {
          Method *gm = class_find_method(ot, GetStr("__get"));
          int gi = cg_func_index(cg, ot, GetStr("__get"));
          if (gm && gi >= 0 && sm && sm->decl->as.function.params.count > 1) {
            Type *ipt = (Type*) sm->decl->as.function.params.items[0]->stype;
            Type *vpt = (Type*) sm->decl->as.function.params.items[1]->stype;
            Type *eff = (gm->type && gm->type->kind == TYPE_ANY) ? &t_number : gm->type;
            unsigned char iw = wasm_type_of(ipt);
            int otmp = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
            int itmp = wasm_add_local(cg->cur, iw) + cg->nparams;
            int vtmp = wasm_add_local(cg->cur, wasm_type_of(eff)) + cg->nparams;
            cg_expr(cg, target->as.index.obj);
            cg_set(cg, otmp);
            cg_expr(cg, target->as.index.index);
            cg_coerce_to(cg, (Type*) target->as.index.index->stype, ipt);
            cg_set(cg, itmp);
            cg_get(cg, otmp);
            cg_get(cg, itmp);
            cg_get(cg, otmp);
            cg_get(cg, itmp);
            cg_call_typed(cg, gi, gm->type);
            if (gm->type && gm->type->kind == TYPE_ANY) { cg_call(cg, cg->import_unbox_f64); }
            wt = cg_expr(cg, n->as.assign.value);
            cg_combine(cg, eff, (Type*) n->as.assign.value->stype, bop, wt, 1);
            cg_tee(cg, vtmp);
            cg_coerce_to(cg, eff, vpt);
            cg_call(cg, fi);
            cg_get(cg, vtmp);
            return wasm_type_of(eff);
          }
        }
        cg_expr(cg, target->as.index.obj);
        cg_expr(cg, target->as.index.index);
        if (sm && sm->decl->as.function.params.count > 0) {
          cg_coerce_to(cg, (Type*) target->as.index.index->stype,
            (Type*) sm->decl->as.function.params.items[0]->stype);
        }
        wt = cg_expr(cg, n->as.assign.value);
        if (sm && sm->decl->as.function.params.count > 1) {
          wt = cg_coerce_to(cg, (Type*) n->as.assign.value->stype,
            (Type*) sm->decl->as.function.params.items[1]->stype);
        }
        tmp = (wt == WASM_F64) ? SCR(cg, scratch_f, WASM_F64) : SCR(cg, scratch2, WASM_I32);
        cg_set(cg, tmp);
        cg_get(cg, tmp);
        if (!cg_try_inline_stack(cg, fi)) { cg_call(cg, fi); }
        cg_get(cg, tmp);
        return wt;
      }
      cg_error(cg, n, "assignment target not supported yet");
      cg_i32(cg, 0);
      return WASM_I32;
    }
    case NODE_BINARY: {
      unsigned char lt = wasm_type_of((Type*) n->as.binary.left->stype);
      unsigned char rt = wasm_type_of((Type*) n->as.binary.right->stype);
      if (cg_is_cmp(n->as.binary.op)) {
        unsigned char icmp = cg_int_compare(n);
        if (icmp) {
          int pos;
          cg_expr_i(cg, n->as.binary.left);
          cg_expr_i(cg, n->as.binary.right);
          pos = (int) cg->cur->code.len;
          cg_op(cg, icmp);
          cg->li_kind = LI_CMP;
          cg->li_pos = pos;
          cg->li_end = (int) cg->cur->code.len;
          return WASM_I32;
        }
      }
      if (n->as.binary.op == TOK_IS || n->as.binary.op == TOK_INSTANCEOF) {
        Type *ct = (Type*) n->as.binary.right->stype;
        if (cg_is_primitive(cg, n->as.binary.left, ct)) { return WASM_I32; }
        cg_expr(cg, n->as.binary.left);
        cg_set(cg, SCR(cg, vtmp2, WASM_I32));
        cg_is_check(cg, ct);
        if (n->as.binary.left->stype && ((Type*) n->as.binary.left->stype)->kind == TYPE_ANY) {
          /* An untyped value may hold a box or null instead of an object. */
          cg_get(cg, SCR(cg, vtmp2, WASM_I32));
          cg_load(cg, 0x28, 0, 2);
          cg_i32(cg, 0x424f5831);
          cg_op(cg, 0x47);
          cg_get(cg, SCR(cg, vtmp2, WASM_I32));
          cg_i32(cg, 0);
          cg_op(cg, 0x47);
          cg_op(cg, 0x71);
          cg_op(cg, 0x71);
        }
        return WASM_I32;
      }
      if (n->as.binary.op == TOK_IN) {
        int ii = cg_func_index(cg, NULL, GetStr("__dynIn"));
        Type *kt = (Type*) n->as.binary.left->stype;
        Type *ct2 = (Type*) n->as.binary.right->stype;
        cg_expr(cg, n->as.binary.right);
        if (ct2 && ct2->kind != TYPE_ANY) { cg_coerce_to(cg, ct2, &t_any); }
        cg_expr(cg, n->as.binary.left);
        if (kt && kt->kind != TYPE_ANY) { cg_coerce_to(cg, kt, &t_any); }
        cg_call(cg, ii);
        cg_exc_check(cg);
        return WASM_I32;
      }
      if (n->as.binary.op == TOK_AS) {
        Type *ct = (Type*) n->as.binary.right->stype;
        Type *lt0 = (Type*) n->as.binary.left->stype;
        if (ct && ct->kind == TYPE_ANY) {
          cg_expr(cg, n->as.binary.left);
          if (lt0 && lt0->kind != TYPE_ANY) { cg_coerce_to(cg, lt0, &t_any); }
          return WASM_I32;
        }
        if (ct && ct->kind == TYPE_STRING && lt0) {
          if (lt0->kind == TYPE_STRING) { return cg_expr(cg, n->as.binary.left); }
          if (lt0->kind == TYPE_ANY) {
            cg_expr(cg, n->as.binary.left);
            cg_set(cg, SCR(cg, vtmp2, WASM_I32));
            cg_get(cg, SCR(cg, vtmp2, WASM_I32));
            cg_call(cg, cg->import_unbox_ref);
            cg_i32(cg, 0);
            cg_get(cg, SCR(cg, vtmp2, WASM_I32));
            cg_call(cg, cg->import_box_tag);
            cg_f64(cg, 2);
            cg_op(cg, 0x61);
            cg_op(cg, 0x1B);
            return WASM_I32;
          }
        }
        if (ct && (ct->kind == TYPE_NUMBER || ct->kind == TYPE_INT || ct->kind == TYPE_UINT ||
            ct->kind == TYPE_BOOL) && lt0 && lt0->kind == ct->kind) {
          return cg_expr(cg, n->as.binary.left);
        }
        cg_expr(cg, n->as.binary.left);
        cg_set(cg, SCR(cg, vtmp2, WASM_I32));
        cg_get(cg, SCR(cg, vtmp2, WASM_I32));
        cg_i32(cg, 0);
        cg_is_check(cg, ct);
        cg_op(cg, 0x1B);
        return WASM_I32;
      }
      unsigned char wt = (lt == WASM_F64 || rt == WASM_F64) ? WASM_F64 : WASM_I32;
      if (n->as.binary.op == TOK_ADD &&
          n->as.binary.left->stype && n->as.binary.right->stype &&
          (((Type*) n->as.binary.left->stype)->kind == TYPE_STRING ||
           ((Type*) n->as.binary.right->stype)->kind == TYPE_STRING)) {
        {
          Type *ltp = (Type*) n->as.binary.left->stype;
          Type *rtp = (Type*) n->as.binary.right->stype;
          cg_expr(cg, n->as.binary.left);
          cg_to_string(cg, ltp, lt);
          cg_expr(cg, n->as.binary.right);
          cg_to_string(cg, rtp, rt);
          cg_concat(cg);
        }
        return WASM_I32;
      }
      if ((n->as.binary.op == TOK_EQ || n->as.binary.op == TOK_NE || n->as.binary.op == TOK_SEQ ||
           n->as.binary.op == TOK_SNE) && (n->as.binary.left->type == NODE_NULL || n->as.binary.right->type == NODE_NULL)) {
        Node *other = n->as.binary.left->type == NODE_NULL ? n->as.binary.right : n->as.binary.left;
        Type *ot = (Type*) other->stype;
        if (ot && ot->kind == TYPE_ANY && (n->as.binary.op == TOK_SEQ || n->as.binary.op == TOK_SNE)) {
          /* === null is true for null only, not for undefined */
          cg_expr(cg, other);
          cg_i32(cg, 0);
          cg_i32(cg, 4);
          cg_call(cg, cg->import_box_ref);
          cg_call(cg, CG_HOOK_BASE + HOOK_STRICT_EQ);
          if (n->as.binary.op == TOK_SNE) { cg_op(cg, 0x45); }
          return WASM_I32;
        }
        if (ot && ot->kind == TYPE_ANY) {
          cg_expr(cg, other);
          cg_i32(cg, 0);
          cg_call(cg, cg->import_value_equal);
          if (n->as.binary.op == TOK_NE || n->as.binary.op == TOK_SNE) { cg_op(cg, 0x45); }
          return WASM_I32;
        }
      }
      if ((n->as.binary.op == TOK_EQ || n->as.binary.op == TOK_NE || n->as.binary.op == TOK_SEQ || n->as.binary.op == TOK_SNE) &&
          n->as.binary.left->stype && n->as.binary.right->stype &&
          ((Type*) n->as.binary.left->stype)->kind == TYPE_ANY && ((Type*) n->as.binary.right->stype)->kind == TYPE_ANY) {
        int strict = n->as.binary.op == TOK_SEQ || n->as.binary.op == TOK_SNE;
        cg_expr(cg, n->as.binary.left);
        cg_expr(cg, n->as.binary.right);
        cg_call(cg, CG_HOOK_BASE + (strict ? HOOK_STRICT_EQ : HOOK_LOOSE_EQ));
        if (n->as.binary.op == TOK_NE || n->as.binary.op == TOK_SNE) { cg_op(cg, 0x45); }
        return WASM_I32;
      }
      if ((n->as.binary.op == TOK_EQ || n->as.binary.op == TOK_NE || n->as.binary.op == TOK_SEQ || n->as.binary.op == TOK_SNE) &&
          n->as.binary.left->stype && n->as.binary.right->stype) {
        /* an untyped value against an object, an array, a function or a class instance: the object is boxed and compared as a value */
        Type *la = (Type*) n->as.binary.left->stype;
        Type *ra = (Type*) n->as.binary.right->stype;
        int lref = la->kind == TYPE_OBJECT || la->kind == TYPE_FUNCTION || la->kind == TYPE_ARRAY || la->kind == TYPE_CLASS;
        int rref = ra->kind == TYPE_OBJECT || ra->kind == TYPE_FUNCTION || ra->kind == TYPE_ARRAY || ra->kind == TYPE_CLASS;
        if ((la->kind == TYPE_ANY && rref) || (lref && ra->kind == TYPE_ANY)) {
          int strict = n->as.binary.op == TOK_SEQ || n->as.binary.op == TOK_SNE;
          cg_expr(cg, n->as.binary.left);
          if (la->kind != TYPE_ANY) { cg_coerce_to(cg, la, &t_any); }
          cg_expr(cg, n->as.binary.right);
          if (ra->kind != TYPE_ANY) { cg_coerce_to(cg, ra, &t_any); }
          cg_call(cg, CG_HOOK_BASE + (strict ? HOOK_STRICT_EQ : HOOK_LOOSE_EQ));
          if (n->as.binary.op == TOK_NE || n->as.binary.op == TOK_SNE) { cg_op(cg, 0x45); }
          return WASM_I32;
        }
      }
      if (cg_is_cmp(n->as.binary.op) && n->as.binary.left->stype && n->as.binary.right->stype &&
          (((Type*) n->as.binary.left->stype)->kind == TYPE_STRING ||
           ((Type*) n->as.binary.right->stype)->kind == TYPE_STRING) &&
          (((Type*) n->as.binary.left->stype)->kind == TYPE_STRING || ((Type*) n->as.binary.left->stype)->kind == TYPE_ANY) &&
          (((Type*) n->as.binary.right->stype)->kind == TYPE_STRING || ((Type*) n->as.binary.right->stype)->kind == TYPE_ANY)) {
        /* a string against a string, or against an untyped value (converted to text) */
        TokenType sop = n->as.binary.op;
        cg_expr(cg, n->as.binary.left);
        if (((Type*) n->as.binary.left->stype)->kind == TYPE_ANY) { cg_call(cg, cg->import_str_of_box); }
        cg_expr(cg, n->as.binary.right);
        if (((Type*) n->as.binary.right->stype)->kind == TYPE_ANY) { cg_call(cg, cg->import_str_of_box); }
        if (sop == TOK_EQ || sop == TOK_SEQ || sop == TOK_NE || sop == TOK_SNE) {
          cg_call(cg, cg->import_str_eq);
          if (sop == TOK_NE || sop == TOK_SNE) { cg_op(cg, 0x45); }
        } else {
          cg_call(cg, cg->import_strcmp);
          cg_toint32(cg);
          cg_i32(cg, 0);
          cg_op(cg, cg_cmp_op(sop, WASM_I32));
        }
        return WASM_I32;
      }
      if (n->as.binary.op == TOK_SEQ || n->as.binary.op == TOK_SNE) {
        Type *a = (Type*) n->as.binary.left->stype;
        Type *b = (Type*) n->as.binary.right->stype;
        int ka = a ? (types_numeric_kind(a) ? 1 : (a->kind == TYPE_STRING ? 2 : (a->kind == TYPE_BOOL ? 3 : 0))) : 0;
        int kb = b ? (types_numeric_kind(b) ? 1 : (b->kind == TYPE_STRING ? 2 : (b->kind == TYPE_BOOL ? 3 : 0))) : 0;
        if (ka && kb && ka != kb) {
          /* === between different primitive types is false (!== is true) */
          cg_expr(cg, n->as.binary.left);
          cg_op(cg, 0x1A);
          cg_expr(cg, n->as.binary.right);
          cg_op(cg, 0x1A);
          cg_i32(cg, n->as.binary.op == TOK_SNE ? 1 : 0);
          return WASM_I32;
        }
      }
      if (n->as.binary.op == TOK_ADD && ((n->as.binary.left->stype && ((Type*) n->as.binary.left->stype)->kind == TYPE_ANY) ||
          (n->as.binary.right->stype && ((Type*) n->as.binary.right->stype)->kind == TYPE_ANY))) {
        Type *lt0 = (Type*) n->as.binary.left->stype;
        Type *rt0 = (Type*) n->as.binary.right->stype;
        cg_expr(cg, n->as.binary.left);
        if (lt0->kind != TYPE_ANY) { cg_coerce_to(cg, lt0, &t_any); }
        cg_expr(cg, n->as.binary.right);
        if (rt0->kind != TYPE_ANY) { cg_coerce_to(cg, rt0, &t_any); }
        return cg_dyn_arith(cg, TOK_ADD);
      }
      {
        /* Arithmetic and comparison work on numbers: untyped values are unboxed and strings parsed. */
        Type *lty = (Type*) n->as.binary.left->stype;
        Type *rty = (Type*) n->as.binary.right->stype;
        int lany = lty && lty->kind == TYPE_ANY, rany = rty && rty->kind == TYPE_ANY;
        int lstr = lty && lty->kind == TYPE_STRING, rstr = rty && rty->kind == TYPE_STRING;
        if (lany || rany || lstr || rstr) { wt = WASM_F64; }
        if (lany && cg_array_num(cg, n->as.binary.left)) { lt = WASM_F64; }
        else if (cg_expr(cg, n->as.binary.left), lany) { cg_call(cg, cg->import_unbox_f64); lt = WASM_F64; }
        else if (lstr) { cg_call(cg, cg_func_index(cg, NULL, GetStr("__toNumber"))); lt = WASM_F64; }
        cg_convert(cg, lt, wt);
        if (rany && cg_array_num(cg, n->as.binary.right)) { rt = WASM_F64; }
        else if (cg_expr(cg, n->as.binary.right), rany) { cg_call(cg, cg->import_unbox_f64); rt = WASM_F64; }
        else if (rstr) { cg_call(cg, cg_func_index(cg, NULL, GetStr("__toNumber"))); rt = WASM_F64; }
        cg_convert(cg, rt, wt);
      }
      if (cg_is_cmp(n->as.binary.op)) {
        int pos = (int) cg->cur->code.len;
        unsigned char cop = cg_cmp_op(n->as.binary.op, wt);
        cg_op(cg, cop);
        /* a comparison of numbers that cannot be NaN has an exact opposite */
        if (wt == WASM_I32 || cop == 0x61 || cop == 0x62 || (cg_nonan(n->as.binary.left) && cg_nonan(n->as.binary.right))) {
          cg->li_kind = LI_CMP;
          cg->li_pos = pos;
          cg->li_end = (int) cg->cur->code.len;
        }
        return WASM_I32;
      }
      cg_binop(cg, n->as.binary.op, wt);
      return wt;
    }
    case NODE_SEQ: {
      int k;
      unsigned char w = WASM_I32;
      for (k = 0; k < n->as.seq.items.count; k++) {
        w = cg_expr(cg, n->as.seq.items.items[k]);
        if (k + 1 < n->as.seq.items.count) { cg_op(cg, 0x1A); }
      }
      return w;
    }
    case NODE_FUNCTION:
      return cg_closure_from_fn(cg, n);
    case NODE_UPDATE: {
      Node one, asg;
      unsigned char wt;
      int inc = n->as.unary.op == TOK_INC;
      if (n->as.unary.operand->type == NODE_IDENT) {
        CGLocal *nl = cg_local(cg, n->as.unary.operand->as.ident.name);
        if (nl && nl->narrow) {
          /* an int variable counts in i32: the wrap-around is the wrap of an int */
          if (!n->as.unary.prefix && cg->discard != n) {
            cg_get(cg, nl->index);
            cg_cvt_i32(cg, nl->is_uint);
            cg_get(cg, nl->index);
            cg_i32(cg, 1);
            cg_op(cg, inc ? 0x6A : 0x6B);
            cg_set(cg, nl->index);
          } else {
            cg_get(cg, nl->index);
            cg_i32(cg, 1);
            cg_op(cg, inc ? 0x6A : 0x6B);
            cg_tee(cg, nl->index);
            cg_cvt_i32(cg, nl->is_uint);
          }
          return WASM_F64;
        }
      }
      memset(&one, 0, sizeof one);
      memset(&asg, 0, sizeof asg);
      one.type = NODE_NUMBER;
      one.line = n->line;
      one.as.number.value = 1;
      one.stype = &t_number;
      asg.type = NODE_ASSIGN;
      asg.line = n->line;
      asg.stype = n->as.unary.operand->stype;
      asg.as.assign.op = inc ? TOK_ADD_ASSIGN : TOK_SUB_ASSIGN;
      asg.as.assign.target = n->as.unary.operand;
      asg.as.assign.value = &one;
      cg->no_wrap = cg->safe_upd == n;
      wt = cg_expr(cg, &asg);
      cg->no_wrap = 0;
      if (n->as.unary.operand->stype && ((Type*) n->as.unary.operand->stype)->kind == TYPE_ANY && wt == WASM_I32) {
        cg_call(cg, cg->import_unbox_f64);
        wt = WASM_F64;
      }
      if (!n->as.unary.prefix && cg->discard != n) {
        cg_convert(cg, wt, WASM_F64);
        cg_f64(cg, 1);
        cg_op(cg, inc ? 0xA1 : 0xA0);
        return WASM_F64;
      }
      return wt;
    }
    case NODE_COND: {
      Type *tt = (Type*) n->as.cond.then_->stype;
      Type *et = (Type*) n->as.cond.else_->stype;
      Type *rt = (Type*) n->stype;
      unsigned char tw;
      unsigned char bw;
      if (!rt) { rt = et; }
      tw = wasm_type_of(rt);
      bw = cg_expr(cg, n->as.cond.cond);
      cg_coerce_cond(cg, bw, n->as.cond.cond);
      cg->nlabels++;
      cg_op(cg, 0x04);
      cg_op(cg, tw);
      bw = cg_expr(cg, n->as.cond.then_);
      if (tt && rt) { cg_coerce_to(cg, tt, rt); } else { cg_convert(cg, bw, tw); }
      cg_op(cg, 0x05);
      bw = cg_expr(cg, n->as.cond.else_);
      if (et && rt) { cg_coerce_to(cg, et, rt); } else { cg_convert(cg, bw, tw); }
      cg_block_end(cg);
      return tw;
    }
    case NODE_LOGICAL: {
      Type *res = (Type*) n->stype;
      Type *lt = (Type*) n->as.binary.left->stype;
      Type *rt = (Type*) n->as.binary.right->stype;
      unsigned char rw;
      int tmp;
      unsigned char w;
      if (!res) { res = &t_bool; }
      rw = wasm_type_of(res);
      tmp = wasm_add_local(cg->cur, rw) + cg->nparams;
      w = cg_expr(cg, n->as.binary.left);
      if (lt) { cg_coerce_to(cg, lt, res); } else { cg_convert(cg, w, rw); }
      cg_tee(cg, tmp);
      if (res->kind == TYPE_ANY) { cg_call(cg, cg->import_truthy); }
      else if (rw == WASM_F64) { cg_f64(cg, 0.0); cg_op(cg, 0x62); }
      cg->nlabels++;
      cg_op(cg, 0x04);
      cg_op(cg, rw);
      if (n->as.binary.op == TOK_LAND) {
        w = cg_expr(cg, n->as.binary.right);
        if (rt) { cg_coerce_to(cg, rt, res); } else { cg_convert(cg, w, rw); }
        cg_op(cg, 0x05);
        cg_get(cg, tmp);
      } else {
        cg_get(cg, tmp);
        cg_op(cg, 0x05);
        w = cg_expr(cg, n->as.binary.right);
        if (rt) { cg_coerce_to(cg, rt, res); } else { cg_convert(cg, w, rw); }
      }
      cg_block_end(cg);
      return rw;
    }
    case NODE_UNARY: {
      unsigned char wt;
      if (n->as.unary.op == TOK_DELETE) {
        Node *op = n->as.unary.operand;
        int di = cg_func_index(cg, NULL, GetStr("__dynDelete"));
        if (op->type == NODE_MEMBER || op->type == NODE_INDEX) {
          Node *obj = op->type == NODE_MEMBER ? op->as.member.obj : op->as.index.obj;
          Type *ot = (Type*) obj->stype;
          cg_expr(cg, obj);
          if (ot && ot->kind != TYPE_ANY) { cg_coerce_to(cg, ot, &t_any); }
          if (op->type == NODE_MEMBER) {
            cg_i32(cg, cg_string(cg, op->as.member.name));
            cg_i32(cg, 2);
            cg_call(cg, cg->import_box_ref);
          } else {
            Type *kt = (Type*) op->as.index.index->stype;
            cg_expr(cg, op->as.index.index);
            if (kt && kt->kind != TYPE_ANY) { cg_coerce_to(cg, kt, &t_any); }
          }
          cg_call(cg, di);
          cg_exc_check(cg);
          return WASM_I32;
        }
        cg_expr(cg, op);
        cg_op(cg, 0x1A);
        cg_i32(cg, 1);
        return WASM_I32;
      }
      wt = cg_expr(cg, n->as.unary.operand);
      if (n->as.unary.op == TOK_SUB || n->as.unary.op == TOK_ADD || n->as.unary.op == TOK_BNOT) {
        Type *ut = (Type*) n->as.unary.operand->stype;
        if (ut && ut->kind == TYPE_STRING) { cg_call(cg, cg_func_index(cg, NULL, GetStr("__toNumber"))); wt = WASM_F64; }
        else if (ut && ut->kind == TYPE_ANY) { cg_call(cg, cg->import_unbox_f64); wt = WASM_F64; }
        else { cg_convert(cg, wt, WASM_F64); wt = WASM_F64; }
      }
      if (n->as.unary.op == TOK_VOID) {
        /* void expr: the expression runs and the result is undefined, the empty reference */
        cg_op(cg, 0x1A);
        cg_i32(cg, 0);
        return WASM_I32;
      }
      if (n->as.unary.op == TOK_TYPEOF) {
        Type *ot = (Type*) n->as.unary.operand->stype;
        const char *name = "object";
        if (ot && ot->kind == TYPE_ANY) {
          cg_tee(cg, SCR(cg, vtmp2, WASM_I32));
          cg_call(cg, cg->import_box_tag);
          cg_set(cg, SCR(cg, fmod_a, WASM_F64));
          cg_i32(cg, cg_string(cg, GetStr("object")));
          cg_i32(cg, cg_string(cg, GetStr("number")));
          cg_get(cg, SCR(cg, fmod_a, WASM_F64)); cg_f64(cg, 0); cg_op(cg, 0x62); cg_op(cg, 0x1B);
          cg_i32(cg, cg_string(cg, GetStr("boolean")));
          cg_get(cg, SCR(cg, fmod_a, WASM_F64)); cg_f64(cg, 1); cg_op(cg, 0x62); cg_op(cg, 0x1B);
          cg_i32(cg, cg_string(cg, GetStr("string")));
          cg_get(cg, SCR(cg, fmod_a, WASM_F64)); cg_f64(cg, 2); cg_op(cg, 0x62); cg_op(cg, 0x1B);
          cg_i32(cg, cg_string(cg, GetStr("undefined")));
          cg_get(cg, SCR(cg, fmod_a, WASM_F64)); cg_f64(cg, 5); cg_op(cg, 0x62); cg_op(cg, 0x1B);
          cg_i32(cg, cg_string(cg, GetStr("function")));
          cg_get(cg, SCR(cg, vtmp2, WASM_I32)); cg_load(cg, 0x28, 4, 2); cg_i32(cg, CG_CLOSURE_CLASS_ID); cg_op(cg, 0x47);
          cg_get(cg, SCR(cg, fmod_a, WASM_F64)); cg_f64(cg, 3); cg_op(cg, 0x62); cg_op(cg, 0x72);
          cg_op(cg, 0x1B);
          return WASM_I32;
        }
        cg_op(cg, 0x1A);
        if (ot) {
          switch (ot->kind) {
            case TYPE_INT: case TYPE_UINT: case TYPE_NUMBER: name = "number"; break;
            case TYPE_STRING: name = "string"; break;
            case TYPE_BOOL: name = "boolean"; break;
            case TYPE_FUNCTION: name = "function"; break;
            case TYPE_VOID: name = "undefined"; break;
            default: break;
          }
        }
        cg_i32(cg, cg_string(cg, string_from_cstr(name)));
        return WASM_I32;
      }
      if (n->as.unary.op == TOK_SUB) { cg_op(cg, 0x9A); return WASM_F64; }
      if (n->as.unary.op == TOK_BNOT) {
        cg_convert(cg, wt, WASM_F64);
        cg_toint32(cg);
        cg_i32(cg, -1);
        cg_op(cg, 0x73);
        cg_op(cg, 0xB7);
        return WASM_F64;
      }
      if (n->as.unary.op == TOK_NOT) { cg_coerce_cond(cg, wt, n->as.unary.operand); cg_op(cg, 0x45); return WASM_I32; }
      return wt;
    }
    case NODE_CALL: {
      Node *callee = n->as.call.callee;
      if (callee->type == NODE_IDENT && !cg->no_devirt) {
        CGLocal *kl = cg_local(cg, callee->as.ident.name);
        Node *kf = kl ? kl->known_fn : NULL;
        if (kf && cg_known_call_ok(kf, n)) {
          int r = cg_inline(cg, cg->self, kf, 0, NULL, &n->as.call.args);
          if (r) {
            if (r == 1) { cg_i32(cg, 0); r = WASM_I32; }
            else if (n->stype != kf->rtype) { r = cg_coerce_to(cg, (Type*) kf->rtype, &t_any); }
            cg->check_pos = (int) cg->cur->code.len;
            return r;
          }
        }
      }
      if (cg_is_closure_call(cg, n)) {
        unsigned char cw = cg_closure_call(cg, n);
        /* a call that was given the type of a closure written at it elsewhere still gets its value as the closure returns it */
        return n->known_call ? cg_coerce_to(cg, &t_any, (Type*) n->stype) : cw;
      }
      if (callee->type == NODE_IDENT && n->as.call.args.count == 1) {
        Node *a0 = n->as.call.args.items[0];
        Type *at = (Type*) a0->stype;
        if (string_equal_cstr(callee->as.ident.name, "String")) {
          unsigned char wt = cg_expr(cg, a0);
          if (at && at->kind == TYPE_STRING) {
            /* String(s) of a null string is "null" */
            cg_tee(cg, SCR(cg, vtmp, WASM_I32));
            cg_op(cg, 0x45);
            cg->nlabels++;
            cg_op(cg, 0x04);
            cg_op(cg, WASM_I32);
            cg_i32(cg, cg_string(cg, GetStr("null")));
            cg_op(cg, 0x05);
            cg_get(cg, SCR(cg, vtmp, WASM_I32));
            cg_block_end(cg);
          } else {
            cg_to_string(cg, at, wt);
          }
          return WASM_I32;
        }
        if (string_equal_cstr(callee->as.ident.name, "Object") && !n->is_cast && !cg_find_gvar(cg, callee->as.ident.name)) {
          cg_expr(cg, a0);
          if (at && at->kind != TYPE_ANY) { cg_coerce_to(cg, at, &t_any); }
          cg_call(cg, cg_func_index(cg, NULL, GetStr("__toObject")));
          cg_note(cg, &t_any);
          return WASM_I32;
        }
        if (string_equal_cstr(callee->as.ident.name, "Number")) {
          unsigned char wt = cg_expr(cg, a0);
          if (at && at->kind == TYPE_STRING) {
            cg_call(cg, cg_func_index(cg, NULL, GetStr("__toNumber")));
          } else if (at && at->kind == TYPE_ANY) {
            cg_call(cg, cg->import_unbox_f64);
          } else {
            cg_convert(cg, wt, WASM_F64);
          }
          return WASM_F64;
        }
        if (string_equal_cstr(callee->as.ident.name, "int") ||
            string_equal_cstr(callee->as.ident.name, "uint")) {
          unsigned char wt = cg_expr(cg, a0);
          if (at && at->kind == TYPE_STRING) {
            cg_f64(cg, 0);
            cg_call(cg, cg_func_index(cg, NULL, GetStr("parseInt")));
          } else if (at && at->kind == TYPE_ANY) {
            cg_call(cg, cg->import_unbox_f64);
          } else {
            cg_convert(cg, wt, WASM_F64);
          }
          cg_wrap_int(cg, string_equal_cstr(callee->as.ident.name, "uint"));
          return WASM_F64;
        }
        if (string_equal_cstr(callee->as.ident.name, "Boolean")) {
          unsigned char wt = cg_expr(cg, a0);
          cg_coerce_cond(cg, wt, a0);
          return WASM_I32;
        }
      }
      if (callee->type == NODE_MEMBER) {
        /* a method of a built-in value type: a direct call with the value as `this` */
        Type *vc = cg_value_class(cg, (Type*) callee->as.member.obj->stype);
        Method *vm = vc ? class_find_method(vc, callee->as.member.name) : NULL;
        int vfi = vm ? (vm->func_index >= 0 ? vm->func_index : cg_func_index(cg, vm->owner, vm->name)) : -1;
        if (vm && !(vm->flags & MOD_STATIC) && vfi >= 0) {
          cg_expr(cg, callee->as.member.obj);
          cg_emit_args(cg, &n->as.call.args, vm->decl);
          return cg_call_typed(cg, vfi, vm->type);
        }
      }
      if (n->is_cast && callee->type == NODE_IDENT) {
        /* Type(value): the value as that class (unboxing an untyped value). */
        Type *to = (Type*) callee->stype;
        Node *a0 = n->as.call.args.items[0];
        Type *at = (Type*) a0->stype;
        cg_expr(cg, a0);
        if (at && at->kind == TYPE_ANY) { cg_unbox(cg, to); }
        return WASM_I32;
      }
      if (callee->type == NODE_IDENT && (string_equal_cstr(callee->as.ident.name, "__reflectGet") ||
          string_equal_cstr(callee->as.ident.name, "__reflectSet") ||
          string_equal_cstr(callee->as.ident.name, "__reflectNames") ||
          string_equal_cstr(callee->as.ident.name, "__reflectAll") ||
          string_equal_cstr(callee->as.ident.name, "__reflectFlags"))) {
        int which = string_equal_cstr(callee->as.ident.name, "__reflectGet") ? 0
          : (string_equal_cstr(callee->as.ident.name, "__reflectSet") ? 1 :
            (string_equal_cstr(callee->as.ident.name, "__reflectNames") ? 2 :
              (string_equal_cstr(callee->as.ident.name, "__reflectAll") ? 3 : 4)));
        int ai;
        for (ai = 0; ai < n->as.call.args.count; ai++) {
          Node *a = n->as.call.args.items[ai];
          Type *at = (Type*) a->stype;
          cg_expr(cg, a);
          if (ai == 0 && at && at->kind != TYPE_ANY && !is_ref_type(at)) { cg_coerce_to(cg, at, &t_any); }
          if (ai == 2 && at && at->kind != TYPE_ANY) { cg_coerce_to(cg, at, &t_any); }
        }
        cg_call(cg, which == 0 ? cg->reflect_get_fn : (which == 1 ? cg->reflect_set_fn : (which == 2 ? cg->reflect_names_fn : (which == 3 ? cg->reflect_all_fn : cg->reflect_flags_fn))));
        if (which == 1) { cg_i32(cg, 0); }
        return WASM_I32;
      }
      if (callee->type == NODE_IDENT && string_equal_cstr(callee->as.ident.name, "__className")) {
        cg_expr(cg, n->as.call.args.items[0]);
        cg_call(cg, cg->classname_fn);
        return WASM_I32;
      }
      if (callee->type == NODE_IDENT && string_equal_cstr(callee->as.ident.name, "__isDynamic")) {
        cg_expr(cg, n->as.call.args.items[0]);
        cg_call(cg, cg->dynamic_fn);
        return WASM_I32;
      }
      if (callee->type == NODE_IDENT && string_equal_cstr(callee->as.ident.name, "__retainT")) {
        Type *at = (Type*) n->as.call.args.items[0]->stype;
        unsigned char wt = cg_expr(cg, n->as.call.args.items[0]);
        if (is_ref_type(at)) { cg_retain(cg); }
        return wt;
      }
      if (callee->type == NODE_IDENT && string_equal_cstr(callee->as.ident.name, "__releaseT")) {
        Type *at = (Type*) n->as.call.args.items[0]->stype;
        cg_expr(cg, n->as.call.args.items[0]);
        if (is_ref_type(at)) { cg_release_value(cg, at); }
        else { cg_op(cg, 0x1A); }
        cg_i32(cg, 0);
        return WASM_I32;
      }
      if (callee->type == NODE_IDENT &&
          string_equal_cstr(callee->as.ident.name, "__cellLoad")) {
        unsigned char wt = wasm_type_of((Type*) n->stype);
        cg_expr_i(cg, n->as.call.args.items[0]);
        if (wt == WASM_F64) { cg_load(cg, 0x2B, 0, 3); }
        else { cg_load(cg, 0x28, 0, 2); }
        cg->check_pos = (int) cg->cur->code.len;
        return wt;
      }
      if (callee->type == NODE_IDENT &&
          string_equal_cstr(callee->as.ident.name, "__replaceT")) {
        /* the cell at the address takes the value: a reference is kept, the one it replaces is let go */
        Node *va = n->as.call.args.items[1];
        Type *vty = (Type*) va->stype;
        unsigned char vt = wasm_type_of(vty);
        cg_expr_i(cg, n->as.call.args.items[0]);
        if (is_ref_type(vty)) {
          int ta = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
          int tv = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
          int to = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
          cg_set(cg, ta);
          cg_expr(cg, va);
          cg_set(cg, tv);
          cg_get(cg, ta);
          cg_load(cg, 0x28, 0, 2);
          cg_set(cg, to);
          cg_get(cg, ta);
          cg_get(cg, tv);
          cg_retain(cg);
          cg_store(cg, 0x36, 0, 2);
          cg_get(cg, to);
          cg_release_value(cg, vty);
        } else {
          cg_expr(cg, va);
          if (vt == WASM_F64) { cg_store(cg, 0x39, 0, 3); }
          else { cg_store(cg, 0x36, 0, 2); }
        }
        cg_i32(cg, 0);
        cg->check_pos = (int) cg->cur->code.len;
        return WASM_I32;
      }
      if (callee->type == NODE_IDENT &&
          string_equal_cstr(callee->as.ident.name, "__cellStore")) {
        unsigned char vt = wasm_type_of((Type*) n->as.call.args.items[1]->stype);
        cg_expr_i(cg, n->as.call.args.items[0]);
        cg_expr(cg, n->as.call.args.items[1]);
        if (vt == WASM_F64) { cg_store(cg, 0x39, 0, 3); }
        else { cg_store(cg, 0x36, 0, 2); }
        cg_i32(cg, 0);
        cg->check_pos = (int) cg->cur->code.len;
        return WASM_I32;
      }
      if (callee->type == NODE_SUPER && cg->self && cg->self->info && cg->self->info->super) {
        Type *sup = cg->self->info->super;
        int fi = cg_func_index(cg, sup, sup->name);
        if (fi < 0) { cg_error(cg, n, "superclass has no constructor"); cg_i32(cg, 0); return WASM_I32; }
        {
          CGLocal *t = cg_local(cg, GetStr("this"));
          if (t) { cg_get(cg, t->index); } else { cg_i32(cg, 0); }
        }
        cg_emit_args(cg, &n->as.call.args, cg_func_decl(cg, fi));
        cg_call(cg, fi);
        cg_exc_check(cg);
        cg_i32(cg, 0);
        return WASM_I32;
      }
      if (callee->type == NODE_MEMBER && callee->as.member.obj->stype &&
          ((Type*) callee->as.member.obj->stype)->kind == TYPE_ANY &&
          string_equal_cstr(callee->as.member.name, "apply")) {
        int ai = cg_func_index(cg, NULL, GetStr("__apply"));
        cg_expr(cg, callee->as.member.obj);
        if (n->as.call.args.count > 1) {
          Node *arr = n->as.call.args.items[1];
          Type *at = (Type*) arr->stype;
          cg_expr(cg, arr);
          if (at && at->kind != TYPE_ANY) { cg_coerce_to(cg, at, &t_any); }
        } else {
          cg_i32(cg, 0);
        }
        cg_call(cg, ai);
        cg_note(cg, &t_any);
        cg_exc_check(cg);
        return WASM_I32;
      }
      if (callee->type == NODE_MEMBER && n->as.call.args.count == 0 &&
          string_equal_cstr(callee->as.member.name, "toString") &&
          callee->as.member.obj->stype && ((Type*) callee->as.member.obj->stype)->kind == TYPE_ANY) {
        /* x.toString() on an untyped value: boxes print as values, objects through their toString() */
        int si = cg_func_index(cg, NULL, GetStr("__str"));
        cg_expr(cg, callee->as.member.obj);
        cg_call(cg, si);
        cg_exc_check(cg);
        cg_coerce_to(cg, &t_string, &t_any);
        return WASM_I32;
      }
      if (callee->type == NODE_MEMBER && callee->as.member.obj->stype &&
          ((Type*) callee->as.member.obj->stype)->kind == TYPE_ANY) {
        /* Method of an untyped value: dispatched through the vtable slot of that name. */
        Method *any = NULL;
        int k, pass;
        /* the first method of that name that takes this many arguments (one that needs more only when there is no other) */
        for (pass = 0; pass < 2 && !any; pass++) {
          for (k = 0; k < cg->nfuncs && !any; k++) {
            Type *o = cg->funcs[k].owner;
            if (o && o->info && !(cg->funcs[k].decl->as.function.flags & MOD_STATIC) && cg_method_visible(cg, o, cg->funcs[k].decl) &&
                string_equal(cg->funcs[k].name, callee->as.member.name) && !o->info->is_interface) {
              Method *cand = class_find_method(o, callee->as.member.name);
              NodeList *ps = cand && cand->decl ? &cand->decl->as.function.params : NULL;
              if (ps && (ps->count >= n->as.call.args.count || (ps->count && ps->items[ps->count - 1]->as.param.rest)) &&
                  (pass || cg_required_params(ps) <= n->as.call.args.count)) { any = cand; }
            }
          }
        }
        if (any) {
          int req = cg_required_params(&any->decl->as.function.params);
          unsigned char r;
          if (n->as.call.args.count < req) {
            /* too few arguments for a method of an untyped value: found out when the call runs */
            cg_i32(cg, cg_string(cg, callee->as.member.name));
            cg_f64(cg, req);
            cg_f64(cg, n->as.call.args.count);
            cg_call(cg, cg_func_index(cg, NULL, GetStr("__argCountError")));
            cg_exc_check(cg);
            cg_i32(cg, 0);
            return WASM_I32;
          }
          cg->no_devirt = 1;
          r = cg_dyn_call(cg, callee->as.member.obj, &n->as.call.args, any);
          cg->no_devirt = 0;
          if (!cg_ret_is_void(any->decl) && any->type) { cg_coerce_to(cg, any->type, &t_any); }
          return r == WASM_F64 ? WASM_I32 : r;
        }
      }
      if (callee->type == NODE_MEMBER) {
        Node *obj = callee->as.member.obj;
        Type *ot = (Type*) obj->stype;
        Method *m = class_find_method(ot, callee->as.member.name);
        if (m && ot && obj->type != NODE_SUPER && m->decl && n->as.call.args.count > 0) {
          /* A method taking ...rest may have a fixed-arity sibling called __<name>: used when the
             number of arguments matches its parameters. */
          NodeList *ps = &m->decl->as.function.params;
          if (ps->count && ps->items[ps->count - 1]->as.param.rest) {
            Method *fast = class_find_method(ot, string_concat(GetStr("__"), callee->as.member.name));
            if (fast && fast->decl && fast->decl->as.function.params.count == n->as.call.args.count &&
                (fast->flags & MOD_STATIC) == (m->flags & MOD_STATIC)) { m = fast; }
          }
        }
        if (m && (m->flags & MOD_STATIC) && cg_is_class_ref(cg, obj)) {
          int fi = cg_func_index(cg, ot, m->name);
          cg_emit_args(cg, &n->as.call.args, m->decl);
          return cg_call_typed(cg, fi, m->type);
        }
        if (obj->type == NODE_SUPER && cg->self && cg->self->info && cg->self->info->super) {
          Type *sup = cg->self->info->super;
          Method *sm = class_find_method(sup, callee->as.member.name);
          int fi = cg_func_index(cg, sup, callee->as.member.name);
          if (!sm || fi < 0) { cg_error(cg, n, "super method not found"); cg_i32(cg, 0); return WASM_I32; }
          {
            CGLocal *t = cg_local(cg, GetStr("this"));
            if (t) { cg_get(cg, t->index); } else { cg_i32(cg, 0); }
          }
          cg_emit_args(cg, &n->as.call.args, sm->decl);
          return cg_call_typed(cg, fi, sm->type);
        }
        if (m && ot && ot->info && !(m->flags & MOD_STATIC)) {
          return cg_dyn_call(cg, obj, &n->as.call.args, m);
        }
        {
          int fi = cg_func_index(cg, ot, callee->as.member.name);
          if (fi < 0) { fi = cg_func_index(cg, NULL, callee->as.member.name); }
          if (fi >= 0) {
            cg_expr(cg, obj);
            cg_emit_args(cg, &n->as.call.args, cg_func_decl(cg, fi));
            return cg_call_typed(cg, fi, m ? m->type : NULL);
          }
        }
        cg_error_name(cg, n, "unknown method", n->as.call.callee->type == NODE_MEMBER ? n->as.call.callee->as.member.name : GetStr("?"));
        cg_i32(cg, 0);
        return WASM_I32;
      }
      {
        int fi;
        if (cg->self) {
          Method *m = class_find_method(cg->self, callee->as.ident.name);
          if (m && (m->flags & MOD_STATIC)) {
            int sfi = cg_func_index(cg, cg->self, callee->as.ident.name);
            cg_emit_args(cg, &n->as.call.args, m->decl);
            return cg_call_typed(cg, sfi, m->type);
          }
          if (m && cg->self->info && cg->self->info->vtable_size > 0 && !cg->self->value_of) {
            return cg_dyn_call(cg, NULL, &n->as.call.args, m);
          }
        }
        fi = cg_func_index(cg, NULL, callee->as.ident.name);
        if (fi < 0 && cg->self) { fi = cg_func_index(cg, cg->self, callee->as.ident.name); }
        if (fi >= 0) {
          int needs_this = 0;
          if (cg->self) {
            Method *m = class_find_method(cg->self, callee->as.ident.name);
            if (m) { needs_this = 1; }
          }
          if (needs_this) {
            CGLocal *t = cg_local(cg, GetStr("this"));
            if (t) { cg_get(cg, t->index); } else { cg_i32(cg, 0); }
          }
          cg_emit_args(cg, &n->as.call.args, cg_func_decl(cg, fi));
          return cg_call_typed(cg, fi, (Type*) n->stype);
        }
      }
      cg_error_name(cg, n, "unknown function", callee->type == NODE_IDENT ? callee->as.ident.name : GetStr("?"));
      cg_i32(cg, 0);
      return WASM_I32;
    }
    case NODE_MEMBER: {
      Type *ot = (Type*) n->as.member.obj->stype;
      Field *f;
      if (cg_is_class_ref(cg, n->as.member.obj)) {
        Method *sg = class_find_accessor(ot, n->as.member.name, MOD_GET);
        if (sg && (sg->flags & MOD_STATIC) && sg->func_index >= 0) {
          return cg_call_typed(cg, sg->func_index, sg->type);
        }
      }
      {
        Type *vc = cg_value_class(cg, ot);
        Method *vg = vc ? class_find_accessor(vc, n->as.member.name, MOD_GET) : NULL;
        int vgi = vg ? (vg->func_index >= 0 ? vg->func_index : cg_func_index(cg, vg->owner, vg->name)) : -1;
        if (vg && vgi >= 0) {
          cg_expr(cg, n->as.member.obj);
          return cg_call_typed(cg, vgi, vg->type);
        }
      }
      if (cg_is_class_ref(cg, n->as.member.obj)) {
        Method *sm = class_find_method(ot, n->as.member.name);
        int sfi = sm && (sm->flags & MOD_STATIC) && sm->decl && !(sm->flags & (MOD_GET | MOD_SET)) ? cg_func_index(cg, sm->owner, sm->name) : -1;
        if (sfi >= 0) { return cg_thunk_value(cg, sfi, sm->owner, sm->decl, -1); }
      }
      if (cg_is_class_ref(cg, n->as.member.obj)) {
        Field *sf = class_find_field(ot, n->as.member.name);
        if (sf && sf->has_const) {
          if (wasm_type_of(sf->type) == WASM_F64) { cg_f64(cg, sf->const_value); }
          else { cg_i32(cg, (int) sf->const_value); }
          return wasm_type_of(sf->type);
        }
        if (sf && sf->global_index >= 0) {
          cg_op(cg, 0x23);
          wasm_buf_leb(&cg->cur->code, (uint32_t) sf->global_index);
          return wasm_type_of(sf->type);
        }
      }
      if (ot && ot->info && ot->info->is_interface) {
        Method *ga = class_find_accessor(ot, n->as.member.name, MOD_GET);
        if (ga) {
          NodeList none = {0};
          return cg_dyn_call(cg, n->as.member.obj, &none, ga);
        }
      }
      if (ot && ot->kind == TYPE_ANY) {
        /* Property of an untyped value: looked up by name at run time. */
        int di = cg_dyn_fn(cg, n->as.member.name, "__dynMember");
        cg_expr(cg, n->as.member.obj);
        cg_i32(cg, cg_string(cg, cg_dyn_key(n->as.member.name)));
        cg_call(cg, di);
        cg_note(cg, &t_any);
        cg_exc_check(cg);
        return WASM_I32;
      }
      f = class_find_field(ot, n->as.member.name);
      if (!f && ot && ot->kind == TYPE_CLASS && ot->info && n->as.member.obj->type != NODE_SUPER) {
        Method *g = class_find_accessor(ot, n->as.member.name, MOD_GET);
        if (g && g->func_index >= 0 && g->decl && !g->owner->value_of && !g->owner->info->is_interface && !(g->flags & MOD_STATIC) &&
            !cg_decl_overridden(cg, g->owner, g->decl)) {
          NodeList none = {0};
          int inl = cg_inline(cg, g->owner, g->decl, 0, n->as.member.obj, &none);
          if (inl) {
            cg->check_pos = (int) cg->cur->code.len;
            return (unsigned char) inl;
          }
        }
      }
      cg_expr(cg, n->as.member.obj);
      if (f) {
        if (cg_needs_null_check(cg, n->as.member.obj)) { cg_null_check(cg); }
        cg_field_load(cg, f->type, 12 + f->offset);
        return wasm_type_of(f->type);
      }
      {
        Method *g = class_find_accessor(ot, n->as.member.name, MOD_GET);
        if (g && g->func_index >= 0) {
          int recv = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
          cg_tee(cg, recv);
          if (n->as.member.obj->type == NODE_SUPER) { cg_call(cg, g->func_index); }
          else { cg_accessor_vcall(cg, g, recv); }
          return wasm_type_of(g->type);
        }
      }
      {
        Method *mm = ot ? class_find_method(ot, n->as.member.name) : NULL;
        int mfi = mm ? cg_func_index(cg, mm->owner, mm->name) : -1;
        if (mfi >= 0 && mm->decl && !(mm->flags & MOD_STATIC)) {
          int tl = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
          cg_set(cg, tl);
          return cg_thunk_value(cg, mfi, mm->owner, mm->decl, tl);
        }
      }
      if (ot && ot->kind == TYPE_CLASS && ot->info && ot->info->dynamic) {
        /* dynamic class: a name it does not declare lives in the property bag */
        int di = cg_func_index(cg, NULL, GetStr("__dynMember"));
        cg_i32(cg, cg_string(cg, n->as.member.name));
        cg_call(cg, di);
        cg_note(cg, &t_any);
        cg_exc_check(cg);
        return WASM_I32;
      }
      cg_error_name(cg, n, "unknown member", n->as.member.name);
      cg_i32(cg, 0);
      return WASM_I32;
    }
    case NODE_INDEX: {
      Type *ot = (Type*) n->as.index.obj->stype;
      int fi = cg_func_index(cg, ot, GetStr("__get"));
      if (ot && (ot->kind == TYPE_ANY || (fi < 0 && ot->kind == TYPE_CLASS && ot->info && ot->info->dynamic))) {
        int di = cg_func_index(cg, NULL, GetStr("__dynGet"));
        Type *it = (Type*) n->as.index.index->stype;
        cg_expr(cg, n->as.index.obj);
        cg_expr(cg, n->as.index.index);
        if (it && it->kind != TYPE_ANY) { cg_coerce_to(cg, it, &t_any); }
        cg_call(cg, di);
        cg_note(cg, &t_any);
        cg_exc_check(cg);
        return WASM_I32;
      }
      if (fi < 0) { cg_error(cg, n, "indexing requires a get method"); cg_i32(cg, 0); return WASM_I32; }
      {
        Method *gm = class_find_method(ot, GetStr("__get"));
        if (gm && gm->decl && gm->owner && !gm->owner->value_of && gm->owner->info && !gm->owner->info->is_interface &&
            !cg->no_devirt && !(gm->flags & MOD_STATIC) && n->as.index.obj->type != NODE_SUPER && !cg_decl_overridden(cg, gm->owner, gm->decl)) {
          NodeList one = {0};
          int inl;
          nodelist_push(cg->arena, &one, n->as.index.index);
          inl = cg_inline(cg, gm->owner, gm->decl, 0, n->as.index.obj, &one);
          if (inl) {
            cg->check_pos = (int) cg->cur->code.len;
            return (unsigned char) inl;
          }
        }
      }
      cg_expr(cg, n->as.index.obj);
      cg_expr(cg, n->as.index.index);
      {
        Method *m = class_find_method(ot, GetStr("__get"));
        if (m && m->decl->as.function.params.count > 0) {
          cg_coerce_to(cg, (Type*) n->as.index.index->stype,
            (Type*) m->decl->as.function.params.items[0]->stype);
        }
        return cg_call_typed(cg, fi, m ? m->type : NULL);
      }
    }
    case NODE_OBJECT: {
      Type *ct = (Type*) n->stype;
      ClassInfo *ci = ct ? ct->info : NULL;
      int ctor, setk, i;
      int ol = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
      if (!ci) { cg_error(cg, n, "object type"); cg_i32(cg, 0); return WASM_I32; }
      ctor = cg_func_index(cg, ct, ct->name);
      setk = cg_func_index(cg, NULL, GetStr("__dynSetName"));
      cg_i32(cg, 12 + ci->size);
      cg_call(cg, cg->import_alloc);
      cg_tee(cg, ol);
      cg_i32(cg, cg_needs_destroy(ct)); cg_store(cg, 0x36, 0, 2);
      cg_get(cg, ol); cg_i32(cg, ci->id); cg_store(cg, 0x36, 4, 2);
      cg_get(cg, ol); cg_i32(cg, ci->vtable_base); cg_store(cg, 0x36, 8, 2);
      if (ctor >= 0) { cg_get(cg, ol); cg_call(cg, ctor); }
      for (i = 0; i < n->as.object.props.count; i++) {
        Node *pr = n->as.object.props.items[i];
        Node *val = pr->as.property.value;
        Type *vt = (Type*) val->stype;
        cg_get(cg, ol);
        cg_i32(cg, cg_string(cg, pr->as.property.key));
        cg_expr(cg, val);
        if (vt && vt->kind != TYPE_ANY) { cg_coerce_to(cg, vt, &t_any); }
        cg_call(cg, setk);
        cg_exc_check(cg);
      }
      cg_get(cg, ol);
      return WASM_I32;
    }
    case NODE_ARRAY: {
      Type *ct = (Type*) n->stype;
      ClassInfo *ci = ct ? ct->info : NULL;
      Method *pm;
      int ctor, pushm, i;
      int arr = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
      if (!ci) { cg_error(cg, n, "array type"); cg_i32(cg, 0); return WASM_I32; }
      ctor = cg_func_index(cg, ct, ct->name);
      pm = class_find_method(ct, GetStr("__push"));
      if (!pm) { pm = class_find_method(ct, GetStr("push")); }
      pushm = pm ? cg_func_index(cg, ct, pm->name) : -1;
      cg_i32(cg, 12 + ci->size);
      cg_call(cg, cg->import_alloc);
      cg_tee(cg, arr);
      cg_i32(cg, cg_needs_destroy(ct)); cg_store(cg, 0x36, 0, 2);
      cg_get(cg, arr); cg_i32(cg, ci->id); cg_store(cg, 0x36, 4, 2);
      cg_get(cg, arr); cg_i32(cg, ci->vtable_base); cg_store(cg, 0x36, 8, 2);
      if (ctor >= 0) {
        NodeList none = {0};
        cg_get(cg, arr);
        cg_emit_args(cg, &none, cg_func_decl(cg, ctor));
        cg_call(cg, ctor);
      }
      for (i = 0; i < n->as.array.items.count; i++) {
        Node *it = n->as.array.items.items[i];
        cg_get(cg, arr);
        cg_expr(cg, it);
        if (pm && pm->decl->as.function.params.count) {
          cg_coerce_to(cg, (Type*) it->stype, (Type*) pm->decl->as.function.params.items[0]->stype);
        }
        if (pushm >= 0) { cg_call(cg, pushm); cg_op(cg, 0x1A); }
      }
      cg_get(cg, arr);
      return WASM_I32;
    }
    case NODE_NEW: {
      Node *callee = n->as.new_.callee;
      Type *ct = (Type*) callee->stype;
      ClassInfo *ci = ct ? ct->info : NULL;
      int fi;
      int simple_ctor = ct && ct->kind == TYPE_CLASS && cg_ctor_simple(ct);
      if (ct && ct->kind == TYPE_CLASS && string_equal_cstr(ct->name, "Array") && n->as.new_.args.count > 0) {
        /* new Array(n) sizes the array; new Array(a, b, ...) is the literal [a, b, ...]. */
        Node lit;
        Node *a0 = n->as.new_.args.items[0];
        Type *at = (Type*) a0->stype;
        int numeric = n->as.new_.args.count == 1 && at &&
          (at->kind == TYPE_INT || at->kind == TYPE_UINT || at->kind == TYPE_NUMBER);
        memset(&lit, 0, sizeof lit);
        lit.type = NODE_ARRAY;
        lit.line = n->line;
        lit.stype = ct;
        /* when whoever asked takes the new array over without a retain, the literal inside must not note it as a temporary either */
        int own = cg->skip_note == n;
        if (!numeric) {
          unsigned char lwt;
          lit.as.array.items = n->as.new_.args;
          if (own) { cg->skip_note = &lit; }
          lwt = cg_expr(cg, &lit);
          if (own) { cg->skip_note = n; }
          return lwt;
        } else {
          int resize = cg_func_index(cg, ct, GetStr("__set_length"));
          int al = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
          if (own) { cg->skip_note = &lit; }
          cg_expr(cg, &lit);
          if (own) { cg->skip_note = n; }
          cg_set(cg, al);
          if (resize >= 0) {
            cg_get(cg, al);
            cg_expr(cg, a0);
            cg_convert(cg, wasm_type_of(at), WASM_F64);
            cg_call(cg, resize);
          }
          cg_get(cg, al);
          return WASM_I32;
        }
      }
      int obj = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
      if (!ci) {
        cg_error(cg, n, "new on non-class type");
        cg_i32(cg, 0);
        return WASM_I32;
      }
      cg_i32(cg, 12 + ci->size);
      cg_call(cg, cg->import_alloc);
      if (!simple_ctor) { cg_call(cg, cg->import_retain); }
      cg_tee(cg, obj);
      cg_i32(cg, cg_needs_destroy(ct));
      cg_store(cg, 0x36, 0, 2);
      cg_get(cg, obj);
      cg_i32(cg, ci->id);
      cg_store(cg, 0x36, 4, 2);
      cg_get(cg, obj);
      cg_i32(cg, ci->vtable_base);
      cg_store(cg, 0x36, 8, 2);
      fi = cg_func_index(cg, ct, ct->name);
      if (fi < 0) {
        const char *d = strstr(ct->name.c_str, ".<");
        if (d) {
          String base = string_from_parts(ct->name.c_str, (size_t) (d - ct->name.c_str));
          fi = cg_func_index(cg, ct, base);
        }
      }
      if (fi < 0) {
        cg_error_name(cg, n, "class has no constructor:", ct ? ct->name : GetStr("?"));
        cg_i32(cg, 0);
        return WASM_I32;
      }
      cg_get(cg, obj);
      cg_emit_args(cg, &n->as.new_.args, cg_func_decl(cg, fi));
      if (simple_ctor && cg_ctor_inlinable(cg, ct, fi) && cg_inline(cg, ct, cg_func_decl(cg, fi), 1, NULL, NULL)) {
        cg_get(cg, obj);
        cg->check_pos = (int) cg->cur->code.len;
        return WASM_I32;
      }
      cg_call(cg, fi);
      cg_get(cg, obj);
      if (!simple_ctor) { cg_inline_unretain(cg); }
      return WASM_I32;
    }
    default:
      cg_error(cg, n, "expression not supported yet");
      cg_i32(cg, 0);
      return WASM_I32;
  }
}

static void cg_switch_emit(Codegen *cg, CGGroup *g, int n, int i, int disc, unsigned char wt) {
  int t, j;
  if (i >= n) { return; }
  if (g[i].is_default) {
    for (j = 0; j < g[i].body.count; j++) { cg_stmt(cg, g[i].body.items[j]); }
    return;
  }
  if (g[i].ntests == 0) {
    cg_i32(cg, 1);
  } else {
    for (t = 0; t < g[i].ntests; t++) {
      cg_get(cg, disc);
      {
        unsigned char tw = cg_expr(cg, g[i].tests[t]);
        cg_convert(cg, tw, wt);
      }
      if (wt == WASM_F64) { cg_op(cg, 0x61); } else { cg_op(cg, 0x46); }
      if (t > 0) { cg_op(cg, 0x72); }
    }
  }
  cg_if_begin(cg);
  for (j = 0; j < g[i].body.count; j++) { cg_stmt(cg, g[i].body.items[j]); }
  cg_op(cg, 0x05);
  cg_switch_emit(cg, g, n, i + 1, disc, wt);
  cg_block_end(cg);
}

