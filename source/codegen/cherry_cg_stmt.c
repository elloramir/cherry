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

static int cg_stmt(Codegen *cg, Node *n) {
  int i;
  if (!n) { return 0; }
  switch (n->type) {
    case NODE_BLOCK:
      for (i = 0; i < n->as.block.stmts.count; i++) {
        if (n == cg->fn_body) { cg->top_stmt = n->as.block.stmts.items[i]; }
        cg_stmt(cg, n->as.block.stmts.items[i]);
      }
      return 0;
    case NODE_VAR:
      for (i = 0; i < n->as.var.decls.count; i++) {
        Node *d = n->as.var.decls.items[i];
        CGLocal *l = cg_local(cg, d->as.vardecl.name);
        unsigned char vt;
        int base = cg->ntmp, as_num = 0;
        if (!d->as.vardecl.init) { continue; }
        if (d->stype && d->as.vardecl.init->stype && ((Type*) d->stype)->kind == ((Type*) d->as.vardecl.init->stype)->kind) {
          cg->skip_note = d->as.vardecl.init;
        }
        if (l && l->narrow && cg_is_numeric_t((Type*) d->as.vardecl.init->stype)) {
          cg_expr_i(cg, d->as.vardecl.init);
          cg_set(cg, l->index);
          cg->skip_note = NULL;
          cg_flush(cg, base);
          continue;
        }
        {
          Type *init_t = (Type*) d->as.vardecl.init->stype;
          if (l && cg_numeric_target((Type*) d->stype) && init_t && init_t->kind == TYPE_ANY && cg_array_num(cg, d->as.vardecl.init)) {
            as_num = 1;
            vt = WASM_F64;
          } else { vt = cg_expr(cg, d->as.vardecl.init); }
        }
        cg->skip_note = NULL;
        (void) vt;
        if (l) {
          Type *dt = (Type*) d->stype;
          Type *it = as_num ? &t_number : (Type*) d->as.vardecl.init->stype;
          cg_coerce_to(cg, it, dt);
          if (is_ref_type(dt)) {
            cg_retain(cg);
            cg_local_get(cg, l);
            cg_release_value(cg, dt);
          }
          cg_local_set(cg, l);
          if (d->as.vardecl.init->type == NODE_FUNCTION && d->as.vardecl.init->is_closure && !d->as.vardecl.init->as.function.name.size &&
              cg_assigned_once(cg->fn_body, d->as.vardecl.name)) { l->known_fn = d->as.vardecl.init; cg_type_known_calls(cg, l->known_fn, d->as.vardecl.name); }
          if (n == cg->top_stmt && d->as.vardecl.init->type == NODE_NEW && l->wtype == WASM_I32 && !l->is_cell && cg_assigned_once(cg->fn_body, d->as.vardecl.name)) { l->nn = 1; }
        }
        cg_flush(cg, base);
      }
      {
        int pure = 1;
        for (i = 0; i < n->as.var.decls.count; i++) {
          Node *init = n->as.var.decls.items[i]->as.vardecl.init;
          if (init && init->type != NODE_CALL && init->type != NODE_NEW && !cg_expr_pure_in(cg, init)) { pure = 0; }
        }
        if (!pure) { cg_exc_check(cg); }
      }
      return 0;
    case NODE_FUNCTION:
      return 0;
    case NODE_EXPRSTMT: {
      int base = cg->ntmp;
      Node *ex = n->as.exprstmt.expr;
      Type *et = (Type*) ex->stype;
      int fresh = (ex->type == NODE_CALL || ex->type == NODE_NEW) && et && is_ref_type(et);
      unsigned char ewt;
      if (fresh) { cg->skip_note = ex; }
      else if (ex->type == NODE_ASSIGN && ex->as.assign.op == TOK_ASSIGN && ex->as.assign.target->type == NODE_IDENT &&
               (ex->as.assign.value->type == NODE_CALL || ex->as.assign.value->type == NODE_NEW)) {
        /* a local takes the new value as its own: it need not be held by a temporary as well */
        CGLocal *tl = cg_local(cg, ex->as.assign.target->as.ident.name);
        Type *lt = (Type*) ex->as.assign.target->stype, *vt = (Type*) ex->as.assign.value->stype;
        if (tl && lt && vt && lt->kind == vt->kind && is_ref_type(lt)) { cg->skip_note = ex->as.assign.value; }
      }
      cg->discard = ex;
      ewt = cg_expr(cg, ex);
      cg->skip_note = NULL;
      if (fresh && ewt == WASM_I32) { cg_discard(cg, et); } else { cg_op(cg, 0x1A); }
      cg_flush(cg, base);
      if (ex->type != NODE_CALL && ex->type != NODE_NEW && !cg_expr_pure_in(cg, ex)) { cg_exc_check(cg); }
      return 0;
    }
    case NODE_IF: {
      int base = cg->ntmp;
      unsigned char ct = cg_expr(cg, n->as.if_.cond);
      cg_coerce_cond(cg, ct, n->as.if_.cond);
      cg_flush(cg, base);
      cg_if_begin(cg);
      cg_stmt(cg, n->as.if_.then_);
      if (n->as.if_.else_) {
        cg_op(cg, 0x05);
        cg_stmt(cg, n->as.if_.else_);
      }
      cg_block_end(cg);
      return 0;
    }
    case NODE_WHILE: {
      unsigned char ct;
      int bidx, lidx, base;
      cg_block_begin(cg, 0); bidx = cg->nlabels - 1;
      cg_block_begin(cg, 1); lidx = cg->nlabels - 1;
      cg_push_brk(cg, bidx);
      cg_push_cont(cg, lidx);
      base = cg->ntmp;
      ct = cg_expr(cg, n->as.while_.cond);
      cg_coerce_cond(cg, ct, n->as.while_.cond);
      cg_flush(cg, base);
      cg_op(cg, 0x45);
      cg_br_if(cg, bidx);
      cg_stmt(cg, n->as.while_.body);
      cg_br(cg, lidx);
      cg->nbrk--; cg->ncont--;
      cg_block_end(cg);
      cg_block_end(cg);
      return 0;
    }
    case NODE_DO: {
      unsigned char ct;
      int bidx, lidx, cidx, base;
      cg_block_begin(cg, 0); bidx = cg->nlabels - 1;
      cg_block_begin(cg, 1); lidx = cg->nlabels - 1;
      cg_block_begin(cg, 0); cidx = cg->nlabels - 1;
      cg_push_brk(cg, bidx);
      cg_push_cont(cg, cidx);
      cg_stmt(cg, n->as.do_.body);
      cg_block_end(cg);
      base = cg->ntmp;
      ct = cg_expr(cg, n->as.do_.cond);
      cg_coerce_cond(cg, ct, n->as.do_.cond);
      cg_flush(cg, base);
      cg_br_if(cg, lidx);
      cg->nbrk--; cg->ncont--;
      cg_block_end(cg);
      cg_block_end(cg);
      return 0;
    }
    case NODE_FOR: {
      int bidx, lidx, cidx, base;
      if (n->as.for_.init && n->as.for_.init->type == NODE_VAR) {
        cg_stmt(cg, n->as.for_.init);
      } else if (n->as.for_.init) {
        base = cg->ntmp;
        cg_expr(cg, n->as.for_.init);
        cg_op(cg, 0x1A);
        cg_flush(cg, base);
      }
      cg_block_begin(cg, 0); bidx = cg->nlabels - 1;
      cg_block_begin(cg, 1); lidx = cg->nlabels - 1;
      if (n->as.for_.cond) {
        unsigned char ct;
        base = cg->ntmp;
        ct = cg_expr(cg, n->as.for_.cond);
        cg_coerce_cond(cg, ct, n->as.for_.cond);
        cg_flush(cg, base);
        cg_op(cg, 0x45);
        cg_br_if(cg, bidx);
      }
      cg_block_begin(cg, 0); cidx = cg->nlabels - 1;
      cg_push_brk(cg, bidx);
      cg_push_cont(cg, cidx);
      cg_stmt(cg, n->as.for_.body);
      cg->nbrk--; cg->ncont--;
      cg_block_end(cg);
      if (n->as.for_.update) {
        base = cg->ntmp;
        cg->discard = n->as.for_.update;
        cg->safe_upd = cg_counter_step(cg, n) ? n->as.for_.update : NULL;
        cg_expr(cg, n->as.for_.update);
        cg_op(cg, 0x1A);
        cg_flush(cg, base);
      }
      cg_br(cg, lidx);
      cg_block_end(cg);
      cg_block_end(cg);
      return 0;
    }
    case NODE_RETURN: {
      int ret_slot = -1;
      int ret_ref = 0;
      int base = cg->ntmp;
      if (cg->inl) {
        /* a return inside a body written at the call: the value goes to the result of the call and the code jumps to its end */
        CGInline *ic = cg->inl;
        if (n->as.ret.value) {
          Node *rv = n->as.ret.value;
          /* a new object has no owner yet: nothing can free it while the body ends, so it is neither held nor released */
          int fresh = !ic->is_void && rv->type == NODE_NEW && rv->stype && ic->ret && ((Type*) rv->stype)->kind == ic->ret->kind;
          int borrowed = !ic->is_void && cg_is_cell_load(rv) && rv->stype && ic->ret && is_ref_type((Type*) rv->stype) && ((Type*) rv->stype)->kind == ic->ret->kind;
          cg->skipped = 0;
          if (fresh || borrowed) { cg->skip_note = rv; }
          cg_expr(cg, rv);
          cg->skip_note = NULL;
          fresh = fresh && cg->skipped;
          if (ic->is_void) { cg_op(cg, 0x1A); }
          else {
            if (ic->ret) { cg_coerce_to(cg, (Type*) rv->stype, ic->ret); }
            if (!fresh && wasm_type_of(ic->ret) == WASM_I32 && is_ref_type(ic->ret) && (cg->ntmp != ic->tmp_base || cg_has_release(cg, ic->first_local))) {
              int konst = cg_last_ins(cg, LI_CONST) && cg->cur->code.p[cg->li_pos] == 0x41 && cg->li_idx >= 0 && cg->li_idx < 65536;
              cg_retain(cg);
              ret_ref = !konst;
            }
            cg_set(cg, ic->result);
          }
        }
        cg_flush_from(cg, ic->tmp_base, 1);
        cg->ntmp = base;
        cg_release_locals(cg, ic->first_local);
        if (ret_ref) {
          cg_get(cg, ic->result);
          cg_inline_unretain(cg);
          cg_op(cg, 0x1A);
        }
        cg_br(cg, ic->label);
        return 0;
      }
      if (n->as.ret.value && n->as.ret.value->stype && ((Type*) n->as.ret.value->stype)->kind == TYPE_VOID) {
        cg_expr(cg, n->as.ret.value);
        cg_op(cg, 0x1A);
      } else if (n->as.ret.value) {
        Node *rv = n->as.ret.value;
        int fresh = rv->type == NODE_NEW && rv->stype && cg->cur_ret && !cg->cur_is_closure && ((Type*) rv->stype)->kind == cg->cur_ret->kind;
        int borrowed = cg_is_cell_load(rv) && rv->stype && cg->cur_ret && !cg->cur_is_closure && is_ref_type((Type*) rv->stype) && ((Type*) rv->stype)->kind == cg->cur_ret->kind;
        cg->skipped = 0;
        if (fresh || borrowed) { cg->skip_note = rv; }
        cg_expr(cg, rv);
        cg->skip_note = NULL;
        fresh = fresh && cg->skipped;
        if (cg->cur_ret) { cg_coerce_to(cg, (Type*) rv->stype, cg->cur_ret); }
        if (!fresh && cg->cur_ret_wtype == WASM_I32 && (cg->cur_is_closure || is_ref_type(cg->cur_ret)) &&
            (cg->ntmp != 0 || cg->nfinally != 0 || cg->ncatch != 0 || cg_has_release(cg, cg->release_from))) {
          cg_retain(cg);
          ret_ref = 1;
        }
        ret_slot = wasm_add_local(cg->cur, cg->cur_ret_wtype) + cg->nparams;
        cg_set(cg, ret_slot);
      }
      cg_flush_from(cg, 0, 0);
      cg->ntmp = base;
      cg_emit_finally_from(cg, 0);
      cg_release_locals(cg, cg->release_from);
      if (ret_ref) {
        cg_get(cg, ret_slot);
        cg_inline_unretain(cg);
        cg_op(cg, 0x1A);
      }
      if (ret_slot >= 0) { cg_get(cg, ret_slot); }
      else if (cg->cur_is_closure) { cg_i32(cg, 0); }
      cg_op(cg, 0x0F);
      return 0;
    }
    case NODE_FORIN: {
      int base = cg->ntmp;
      Node *iter = n->as.forin.iter;
      Type *ct = (Type*) iter->stype;
      CGLocal *lv = NULL;
      int geti, bidx, lidx, cidx;
      int len_tmp = wasm_add_local(cg->cur, WASM_F64) + cg->nparams;
      if (n->as.forin.decl->type == NODE_VAR && n->as.forin.decl->as.var.decls.count) {
        lv = cg_local(cg, n->as.forin.decl->as.var.decls.items[0]->as.vardecl.name);
      }
      int it = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
      int ix = wasm_add_local(cg->cur, WASM_F64) + cg->nparams;
      int nonlist = !(ct && ct->kind == TYPE_CLASS && string_equal_cstr(ct->name, "Array")) &&
        !(ct && ct->kind == TYPE_CLASS && class_find_method(ct, GetStr("__get")) &&
          (class_find_field(ct, GetStr("length")) || class_find_accessor(ct, GetStr("length"), MOD_GET)) &&
          n->as.forin.each);
      cg_expr(cg, iter);
      if (nonlist || !n->as.forin.each) {
        /* for-in walks the keys, for-each the values, of any iterable value. */
        Type *itype = (Type*) iter->stype;
        int ki = cg_func_index(cg, NULL, string_from_cstr(n->as.forin.each ? "__values" : "__keys"));
        if (itype && itype->kind != TYPE_ANY) { cg_coerce_to(cg, itype, &t_any); }
        cg_call(cg, ki);
        cg_note(cg, (Type*) cg_func_decl(cg, ki)->stype);
        cg_exc_check(cg);
        ct = (Type*) cg_func_decl(cg, ki)->stype;
      }
      cg_set(cg, it);
      cg_f64(cg, 0.0);
      cg_set(cg, ix);
      geti = cg_func_index(cg, ct, GetStr("__get"));
      cg_block_begin(cg, 0); bidx = cg->nlabels - 1;
      cg_block_begin(cg, 1); lidx = cg->nlabels - 1;
      {
        Field *lf = class_find_field(ct, GetStr("length"));
        if (lf) {
          cg_get(cg, it);
          cg_field_load(cg, lf->type, 12 + lf->offset);
          cg_convert(cg, wasm_type_of(lf->type), WASM_F64);
        } else {
          Method *get = class_find_accessor(ct, GetStr("length"), MOD_GET);
          int fi = !get ? -1 : (get->func_index >= 0 ? get->func_index : cg_func_index(cg, get->owner, get->name));
          if (fi >= 0) {
            cg_get(cg, it);
            cg_call_typed(cg, fi, get->type);
            cg_convert(cg, wasm_type_of(get->type), WASM_F64);
          } else {
            cg_f64(cg, 0);
          }
        }
        cg_set(cg, len_tmp);
      }
      cg_get(cg, ix);
      cg_get(cg, len_tmp);
      cg_op(cg, 0x66);
      cg_br_if(cg, bidx);
      cg_block_begin(cg, 0); cidx = cg->nlabels - 1;
      cg_push_brk(cg, bidx);
      cg_push_cont(cg, cidx);
      cg_get(cg, it);
      cg_get(cg, ix);
      {
        Method *gm = class_find_method(ct, GetStr("__get"));
        if (geti >= 0) { cg_call_typed(cg, geti, gm ? gm->type : NULL); }
        else { cg_i32(cg, 0); }
        if (lv) {
          Type *vt = (Type*) n->as.forin.decl->as.var.decls.items[0]->stype;
          cg_coerce_to(cg, gm ? gm->type : NULL, vt);
          if (is_ref_type(vt)) {
            cg_retain(cg);
            cg_local_get(cg, lv);
            cg_release_value(cg, vt);
          }
          cg_local_set(cg, lv);
        } else { cg_op(cg, 0x1A); }
      }
      cg_stmt(cg, n->as.forin.body);
      cg->nbrk--; cg->ncont--;
      cg_block_end(cg);
      cg_get(cg, ix);
      cg_f64(cg, 1.0);
      cg_op(cg, 0xA0);
      cg_set(cg, ix);
      cg_br(cg, lidx);
      cg_block_end(cg);
      cg_block_end(cg);
      cg_flush(cg, base);
      return 0;
    }
    case NODE_SWITCH: {
      NodeList *cases = &n->as.switch_.cases;
      Type *dt = (Type*) n->as.switch_.disc->stype;
      unsigned char wt = wasm_type_of(dt);
      int is_str = dt && dt->kind == TYPE_STRING;
      int disc_tmp;
      int base = cg->ntmp;
      int ncase = cases->count, i, end_idx, default_i = -1;
      int *idx = malloc(sizeof(int) * (size_t) (ncase + 1));
      cg_expr(cg, n->as.switch_.disc);
      if (dt && dt->kind == TYPE_ANY) { cg_call(cg, cg->import_unbox_f64); wt = WASM_F64; }
      disc_tmp = wasm_add_local(cg->cur, wt) + cg->nparams;
      cg_set(cg, disc_tmp);
      /* One block per case, innermost first: a match branches to its block's end, where the
      ** case body follows, so a body without `break` falls into the next one. */
      cg_block_begin(cg, 0); end_idx = cg->nlabels - 1;
      cg_push_brk(cg, end_idx);
      for (i = ncase - 1; i >= 0; i--) { cg_block_begin(cg, 0); idx[i] = cg->nlabels - 1; }
      for (i = 0; i < ncase; i++) {
        Node *c = cases->items[i];
        Node *test = c->as.case_.test;
        unsigned char tw;
        Type *tt;
        if (!test) { default_i = i; continue; }
        tt = (Type*) test->stype;
        cg_get(cg, disc_tmp);
        tw = cg_expr(cg, test);
        if (is_str) { cg_call(cg, cg->import_str_eq); }
        else {
          cg_convert(cg, tw, wt);
          cg_op(cg, wt == WASM_F64 ? 0x61 : 0x46);
        }
        (void) tt;
        cg_br_if(cg, idx[i]);
      }
      if (default_i >= 0) { cg_br(cg, idx[default_i]); } else { cg_br(cg, end_idx); }
      for (i = 0; i < ncase; i++) {
        int k;
        cg_block_end(cg);
        for (k = 0; k < cases->items[i]->as.case_.body.count; k++) {
          cg_stmt(cg, cases->items[i]->as.case_.body.items[k]);
        }
      }
      cg->nbrk--;
      cg_block_end(cg);
      cg_flush(cg, base);
      free(idx);
      return 0;
    }
    case NODE_THROW: {
      Type *vt = (Type*) n->as.throw_.value->stype;
      int base = cg->ntmp;
      cg_expr(cg, n->as.throw_.value);
      if (vt && vt->kind != TYPE_ANY) { cg_coerce_to(cg, vt, &t_any); }
      cg_retain(cg);
      cg_set(cg, SCR(cg, vtmp, WASM_I32));
      cg_flush_from(cg, 0, 0);
      cg->ntmp = base;
      cg_get(cg, SCR(cg, vtmp, WASM_I32));
      cg_gset(cg, cg->exc_global);
      cg_exc_check(cg);
      return 0;
    }
    case NODE_TRY: {
      NodeList *catches = &n->as.try_.catches;
      int slot = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
      int cidx, hidx, i;
      int has_finally = n->as.try_.finally_ != NULL;
      cg_gget(cg, cg->exc_global);
      cg_set(cg, slot);
      cg_i32(cg, 0);
      cg_gset(cg, cg->exc_global);
      cg_block_begin(cg, 0); cidx = cg->nlabels - 1;
      cg->catch_stack[cg->ncatch++] = cidx;
      if (has_finally) { cg->finally_stack[cg->nfinally++] = n->as.try_.finally_; }
      cg_stmt(cg, n->as.try_.body);
      if (has_finally) { cg->nfinally--; }
      cg->ncatch--;
      cg_block_end(cg);
      if (has_finally) { cg->finally_stack[cg->nfinally++] = n->as.try_.finally_; }
      cg_gget(cg, cg->exc_global);
      cg_if_begin(cg);
      hidx = cg->nlabels - 1;
      cg_clear_pool(cg);
      if (catches->count > 0) { cg->catch_stack[cg->ncatch++] = hidx; }
      for (i = 0; i < catches->count; i++) {
        Node *c = catches->items[i];
        CGLocal *cv;
        {
          /* every catch clause has its own wasm local; shadow the name with it while its body is generated */
          Type *ctp = (Type*) c->stype;
          CGLocal alias;
          memset(&alias, 0, sizeof alias);
          alias.name = c->as.catch_.name;
          alias.index = c->as.catch_.slot;
          alias.wtype = wasm_type_of(ctp);
          alias.is_ref = is_ref_type(ctp);
          alias.is_cell = 0;
          alias.owns_cell = 0;
          alias.type = ctp;
          cg_locals_room(cg);
          cg->locals[cg->nlocals++] = alias;
          cv = &cg->locals[cg->nlocals - 1];
        }
        cg_catch_match(cg, (Type*) c->stype);
        cg_if_begin(cg);
        cg_gget(cg, cg->exc_global);
        if (cv) {
          if (c->stype && ((Type*) c->stype)->kind != TYPE_ANY) { cg_unbox(cg, (Type*) c->stype); }
          cg_local_set(cg, cv);
        } else { cg_op(cg, 0x1A); }
        cg_i32(cg, 0);
        cg_gset(cg, cg->exc_global);
        cg_stmt(cg, c->as.catch_.body);
        cg->nlocals--;
        cg_op(cg, 0x05);
      }
      for (i = 0; i < catches->count; i++) { cg_block_end(cg); }
      if (catches->count > 0) { cg->ncatch--; }
      cg_block_end(cg);
      if (has_finally) { cg->nfinally--; }

      if (has_finally) { cg_run_finally(cg, n->as.try_.finally_); }
      cg_exc_check(cg);
      cg_gget(cg, cg->exc_global);
      cg_op(cg, 0x45);
      cg_if_begin(cg);
      cg_get(cg, slot);
      cg_gset(cg, cg->exc_global);
      cg_block_end(cg);
      return 0;
    }
    case NODE_BREAK: {
      int t = cg_find_jump(cg->brk_name, cg->nbrk, n->as.jump.label);
      if (t >= 0) {
        cg_emit_finally_from(cg, cg->brk_finally[t]);
        cg_br(cg, cg->brk[t]);
      }
      else { cg_error(cg, n, n->as.jump.label.size ? "unknown label in break" : "break outside loop"); }
      return 0;
    }
    case NODE_CONTINUE: {
      int t = cg_find_jump(cg->cont_name, cg->ncont, n->as.jump.label);
      if (t >= 0) {
        cg_emit_finally_from(cg, cg->cont_finally[t]);
        cg_br(cg, cg->cont[t]);
      }
      else { cg_error(cg, n, n->as.jump.label.size ? "unknown label in continue" : "continue outside loop"); }
      return 0;
    }
    case NODE_LABEL: {
      Node *t = n->as.label.target;
      int is_loop = t && (t->type == NODE_WHILE || t->type == NODE_DO || t->type == NODE_FOR ||
                          t->type == NODE_FORIN);
      if (is_loop) {
        cg->pending_label = n->as.label.name;
        return cg_stmt(cg, t);
      } else {
        int bidx;
        cg_block_begin(cg, 0); bidx = cg->nlabels - 1;
        cg->pending_label = n->as.label.name;
        cg_push_brk(cg, bidx);
        cg->pending_label.size = 0;
        cg->pending_label.c_str = NULL;
        cg_stmt(cg, t);
        cg->nbrk--;
        cg_block_end(cg);
        return 0;
      }
    }
    case NODE_USENS:
    case NODE_NAMESPACE:
      return 0;
    default:
      cg_error(cg, n, "statement not supported yet");
      return 0;
  }
}

static int cg_func_index(Codegen *cg, Type *owner, String name) {
  int i;
  for (;;) {
    for (i = cg->nfuncs - 1; i >= 0; i--) {
      if (!string_equal(cg->funcs[i].name, name)) { continue; }
      if (cg->funcs[i].owner == owner) { return cg->funcs[i].index; }
    }
    if (owner && owner->info) { owner = owner->info->super; }
    else { break; }
  }
  return -1;
}

static Node* cg_func_decl(Codegen *cg, int index) {
  int i;
  for (i = 0; i < cg->nfuncs; i++) {
    if (cg->funcs[i].index == index) { return cg->funcs[i].decl; }
  }
  return NULL;
}

static int cg_ret_is_void(Node *fn) {
  return !fn->as.function.rettype.size ||
    string_equal_cstr(fn->as.function.rettype, "void");
}

/* A finally block runs with any pending exception set aside, so the calls it
** makes are not cut short; the exception comes back unless the block threw. */
static void cg_run_finally(Codegen *cg, Node *block) {
  int save = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
  cg_gget(cg, cg->exc_global);
  cg_set(cg, save);
  cg_i32(cg, 0);
  cg_gset(cg, cg->exc_global);
  cg_stmt(cg, block);
  cg_gget(cg, cg->exc_global);
  cg_op(cg, 0x45);
  cg_if_begin(cg);
  cg_get(cg, save);
  cg_gset(cg, cg->exc_global);
  cg_block_end(cg);
}

static void cg_emit_finally_from(Codegen *cg, int from) {
  int saved = cg->nfinally;
  int i;
  for (i = saved - 1; i >= from; i--) {
    Node *finally_ = cg->finally_stack[i];
    cg->nfinally = i;
    cg_run_finally(cg, finally_);
  }
  cg->nfinally = saved;
}

static void cg_catch_tag(Codegen *cg, double tag) {
  cg_gget(cg, cg->exc_global);
  cg_call(cg, cg->import_box_tag);
  cg_f64(cg, tag);
  cg_op(cg, 0x61);
}

static void cg_catch_match(Codegen *cg, Type *type) {
  if (!type || type->kind == TYPE_ANY) { cg_i32(cg, 1); return; }
  switch (type->kind) {
    case TYPE_NUMBER: case TYPE_INT: case TYPE_UINT: cg_catch_tag(cg, 0.0); return;
    case TYPE_BOOL: cg_catch_tag(cg, 1.0); return;
    case TYPE_STRING: cg_catch_tag(cg, 2.0); return;
    case TYPE_NULL: cg_catch_tag(cg, 4.0); return;
    case TYPE_CLASS:
      cg_i32(cg, 0);
      cg_set(cg, SCR(cg, scratch2, WASM_I32));
      cg_catch_tag(cg, 3.0);
      cg_if_begin(cg);
      cg_gget(cg, cg->exc_global);
      cg_call(cg, cg->import_unbox_ref);
      cg_set(cg, SCR(cg, vtmp2, WASM_I32));
      cg_is_check(cg, type);
      cg_set(cg, SCR(cg, scratch2, WASM_I32));
      cg_block_end(cg);
      cg_get(cg, SCR(cg, scratch2, WASM_I32));
      return;
    case TYPE_OBJECT: case TYPE_ARRAY: case TYPE_FUNCTION:
      cg_catch_tag(cg, 3.0);
      return;
    default:
      cg_i32(cg, 0);
      return;
  }
}

/* A function that cannot throw: it calls nothing, throws nothing, and only reads and writes numbers, booleans and the fields of this.
** A call to one needs no check of the exception flag afterwards. */
typedef struct LeafUd {
  int ok;
  Codegen *cg;
  int stmt;
} LeafUd;

static int cb_leaf(Node *n, void *ud) {
  int *ok = &((LeafUd*) ud)->ok;
  Codegen *cg = ((LeafUd*) ud)->cg;
  Type *t;
  switch (n->type) {
    case NODE_CALL: case NODE_NEW: case NODE_THROW: case NODE_TRY: case NODE_FUNCTION: case NODE_INDEX:
    case NODE_FORIN: case NODE_OBJECT: case NODE_ARRAY: case NODE_NAMESPACE: case NODE_USENS:
      *ok = 0;
      return 1;
    case NODE_MEMBER:
      if (n->as.member.obj->type != NODE_THIS) {
        Node *o = n->as.member.obj;
        CGLocal *l = cg && o->type == NODE_IDENT ? cg_local(cg, o->as.ident.name) : NULL;
        if (!l || !l->nn || !o->stype || !class_find_field((Type*) o->stype, n->as.member.name)) { *ok = 0; return 1; }
      }
      return 0;
    case NODE_BINARY: case NODE_ASSIGN: case NODE_UNARY: case NODE_UPDATE: case NODE_COND: case NODE_LOGICAL:
      if (((LeafUd*) ud)->stmt) {
        Node *tg = n->type == NODE_ASSIGN ? n->as.assign.target : (n->type == NODE_UPDATE ? n->as.unary.operand : NULL);
        if (tg && tg->type == NODE_INDEX) { *ok = 0; return 1; }
      }
      t = (Type*) n->stype;
      if (!t || t->kind == TYPE_ANY || t->kind == TYPE_UNKNOWN || t->kind == TYPE_CLASS || t->kind == TYPE_OBJECT || t->kind == TYPE_ARRAY ||
          (n->type == NODE_BINARY && (n->as.binary.op == TOK_IN || n->as.binary.op == TOK_INSTANCEOF || n->as.binary.op == TOK_IS || n->as.binary.op == TOK_AS))) {
        *ok = 0;
        return 1;
      }
      if (n->type == NODE_BINARY && n->as.binary.op == TOK_ADD && t->kind == TYPE_STRING) {
        Type *l = (Type*) n->as.binary.left->stype, *r = (Type*) n->as.binary.right->stype;
        if (!l || !r || (l->kind != TYPE_STRING && l->kind != TYPE_NUMBER && l->kind != TYPE_INT && l->kind != TYPE_UINT) ||
            (r->kind != TYPE_STRING && r->kind != TYPE_NUMBER && r->kind != TYPE_INT && r->kind != TYPE_UINT)) { *ok = 0; return 1; }
      }
      return 0;
    default:
      return 0;
  }
}

static int cg_is_leaf(Node *decl) {
  if (!decl || decl->type != NODE_FUNCTION || !decl->as.function.body) { return 0; }
  if (!decl->leaf) {
    LeafUd u = { 1, NULL, 0 };
    ast_walk(decl->as.function.body, cb_leaf, &u);
    decl->leaf = u.ok ? 1 : 2;
  }
  return decl->leaf == 1;
}

/* An expression that cannot leave an exception pending: the statement that holds it need not look at the flag afterwards. */
static int cg_expr_pure(Node *e) {
  LeafUd u = { 1, NULL, 0 };
  if (!e) { return 1; }
  ast_walk(e, cb_leaf, &u);
  return u.ok;
}

static int cg_expr_pure_in(Codegen *cg, Node *e) {
  LeafUd u = { 1, cg, 1 };
  if (!e) { return 1; }
  ast_walk(e, cb_leaf, &u);
  return u.ok;
}

static unsigned char cg_call_typed(Codegen *cg, int fi, Type *ret_type) {
  Node *decl = cg_func_decl(cg, fi);
  int leaf = cg_is_leaf(decl) || fi >= CG_INTRINSIC_BASE;
  int inl = cg_try_inline_stack(cg, fi);
  if (inl) {
    if (inl == 1) { cg_i32(cg, 0); inl = WASM_I32; }
    cg->check_pos = (int) cg->cur->code.len;
    return (unsigned char) inl;
  }
  cg_call(cg, fi);
  if (decl && cg_ret_is_void(decl)) {
    if (!leaf) { cg_exc_check(cg); }
    cg_i32(cg, 0);
    cg->check_pos = (int) cg->cur->code.len;
    return WASM_I32;
  }
  {
    unsigned char wt = ret_type ? wasm_type_of(ret_type) : WASM_I32;
    int tmp = wt == WASM_F64 ? SCR(cg, scratch_f, WASM_F64) : SCR(cg, scratch2, WASM_I32);
    if (leaf) {
      cg->check_pos = (int) cg->cur->code.len;
      return wt;
    }
    cg_set(cg, tmp);
    cg_exc_check(cg);
    cg_get(cg, tmp);
    cg->check_pos = (int) cg->cur->code.len;
    return wt;
  }
}

static void cg_emit_intrinsic_args(Codegen *cg, int id, NodeList *args, Node *decl) {
  const char *kinds = intrinsic_args[id];
  int i;
  for (i = 0; i < args->count && kinds[i]; i++) {
    Node *a = args->items[i];
    Type *at = (Type*) a->stype;
    Type *pt = (Type*) decl->as.function.params.items[i]->stype;
    if (kinds[i] == 'i') {
      if (cg_is_numeric_t(at)) { cg_expr_i(cg, a); }
      else { cg_expr(cg, a); cg_coerce_to(cg, at, pt); cg_toint32(cg); }
    } else {
      cg_expr(cg, a);
      if (pt) { cg_coerce_to(cg, at, pt); }
    }
  }
}

static void cg_emit_args(Codegen *cg, NodeList *args, Node *decl) {
  int i;
  int intr = decl && (decl->as.function.flags & MOD_NATIVE) ? cg_intrinsic_id(decl->as.function.name) : -1;
  int nparams = decl ? decl->as.function.params.count : 0;
  int rest = nparams && decl->as.function.params.items[nparams - 1]->as.param.rest;
  if (intr >= 0 && args->count == nparams) { cg_emit_intrinsic_args(cg, intr, args, decl); return; }
  if (rest) {
    Node *rp = decl->as.function.params.items[nparams - 1];
    Node lit;
    nparams--;
    for (i = 0; i < args->count && i < nparams; i++) {
      Node *a = args->items[i];
      Type *pt = (Type*) decl->as.function.params.items[i]->stype;
      cg_expr(cg, a);
      if (pt) { cg_coerce_to(cg, (Type*) a->stype, pt); }
    }
    for (i = args->count; i < nparams; i++) {
      Node *p = decl->as.function.params.items[i];
      if (p->as.param.value) {
        cg_expr(cg, p->as.param.value);
        if (p->stype && p->as.param.value->stype) { cg_coerce_to(cg, (Type*) p->as.param.value->stype, (Type*) p->stype); }
      }
      else if (wasm_type_from_name(p->as.param.type) == WASM_F64) { cg_f64(cg, 0); }
      else { cg_i32(cg, 0); }
    }
    memset(&lit, 0, sizeof lit);
    lit.type = NODE_ARRAY;
    lit.line = decl->line;
    lit.stype = rp->stype;
    for (i = nparams; i < args->count; i++) { nodelist_push(cg->arena, &lit.as.array.items, args->items[i]); }
    cg_expr(cg, &lit);
    return;
  }
  for (i = 0; i < args->count; i++) {
    Node *a = args->items[i];
    cg_expr(cg, a);
    if (i < nparams) {
      Type *pt = (Type*) decl->as.function.params.items[i]->stype;
      Type *at = (Type*) a->stype;
      if (pt) { cg_coerce_to(cg, at, pt); }
    }
  }
  for (i = args->count; i < nparams; i++) {
    Node *p = decl->as.function.params.items[i];
    if (p->as.param.value) {
      cg_expr(cg, p->as.param.value);
      if (p->stype && p->as.param.value->stype) { cg_coerce_to(cg, (Type*) p->as.param.value->stype, (Type*) p->stype); }
    }
    else if (wasm_type_from_name(p->as.param.type) == WASM_F64) { cg_f64(cg, 0); }
    else { cg_i32(cg, 0); }
  }
}

