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


static void cg_error(Codegen *cg, Node *n, const char *msg) {
  fprintf(stderr, "%s:%d: error: %s\n", ast_file_of(n, cg->filename), n ? n->line : 0, msg);
  cg->errors++;
}

/* Error that names the identifier involved. */
static void cg_error_name(Codegen *cg, Node *n, const char *what, String name) {
  fprintf(stderr, "%s:%d: error: %s '%.*s'\n", ast_file_of(n, cg->filename), n ? n->line : 0, what, (int) name.size, name.c_str);
  cg->errors++;
}

static int is_ref_type(Type *t) {
  if (!t) { return 0; }
  switch (t->kind) {
    case TYPE_STRING: case TYPE_OBJECT: case TYPE_FUNCTION:
    case TYPE_ARRAY: case TYPE_CLASS: case TYPE_ANY:
      return 1;
    default:
      return 0;
  }
}

static unsigned char wasm_type_of(Type *t) {
  if (!t) { return WASM_I32; }
  switch (t->kind) {
    case TYPE_INT: case TYPE_UINT: case TYPE_NUMBER:
      return WASM_F64;
    default:
      return WASM_I32;
  }
}

static unsigned char wasm_type_from_name(String s) {
  if (string_equal_cstr(s, "int") || string_equal_cstr(s, "uint") ||
      string_equal_cstr(s, "Number")) {
    return WASM_F64;
  }
  return WASM_I32;
}

static int cg_sig(Codegen *cg, const unsigned char *params, int nparams,
    int has_result, unsigned char result) {
  int i;
  for (i = 0; i < cg->wasm.ntypes; i++) {
    WasmType *t = &cg->wasm.types[i];
    if (t->nparams != nparams || t->has_result != has_result) { continue; }
    if (t->has_result && t->result != result) { continue; }
    if (nparams && memcmp(t->params, params, (size_t) nparams) != 0) { continue; }
    return i;
  }
  return wasm_add_type(&cg->wasm, params, nparams, result, has_result);
}

/* The wasm parameter types of `fn` (the receiver first when `recv` is not 0) and its result, for cg_sig. Returns the number of parameters. */
static int cg_fn_sig(Node *fn, unsigned char recv, unsigned char *params, int *has_result, unsigned char *result) {
  int np = 0;
  int i;
  if (recv) { params[np++] = recv; }
  for (i = 0; i < fn->as.function.params.count && np < WASM_PARAMS_MAX; i++) {
    params[np++] = wasm_type_from_name(fn->as.function.params.items[i]->as.param.type);
  }
  *has_result = 0;
  *result = 0;
  if (fn->as.function.rettype.size && !string_equal_cstr(fn->as.function.rettype, "void")) {
    *has_result = 1;
    *result = wasm_type_from_name(fn->as.function.rettype);
  }
  return np;
}

static int cg_string(Codegen *cg, String s) {
  int i;
  char *buf;
  int off;
  for (i = 0; i < cg->nstrings; i++) {
    if (string_equal(cg->strings[i].value, s)) { return cg->strings[i].offset; }
  }
  if (cg->nstrings == cg->cstrings) {
    cg->cstrings = cg->cstrings ? cg->cstrings * 2 : 8;
    cg->strings = realloc(cg->strings, sizeof(CGString) * (size_t) cg->cstrings);
  }
  buf = arena_alloc(cg->arena, s.size + 1, 1);
  memcpy(buf, s.c_str, s.size);
  buf[s.size] = '\0';
  {
    /* [length:u32][bytes][NUL]: the reference points at the bytes */
    unsigned char *len = arena_alloc(cg->arena, 8, 1);
    int start = cg->data_next;
    len[0] = (unsigned char) s.size; len[1] = (unsigned char) (s.size >> 8);
    len[2] = (unsigned char) (s.size >> 16); len[3] = (unsigned char) (s.size >> 24);
    len[4] = len[5] = len[6] = len[7] = 0;
    wasm_add_data(&cg->wasm, start, (const char*) len, 8);
    off = start + 8;
    wasm_add_data(&cg->wasm, off, buf, s.size + 1);
    cg->data_next = (off + (int) s.size + 1 + 3) & ~3;
  }
  cg->strings[cg->nstrings].value = s;
  cg->strings[cg->nstrings].offset = off;
  cg->nstrings++;
  return off;
}

static CGLocal* cg_local(Codegen *cg, String name) {
  int i;
  int low = cg->inl ? cg->inl->local_base : 0;   /* a body written at a call does not see the locals of the caller */
  for (i = cg->nlocals - 1; i >= low; i--) {
    if (string_equal(cg->locals[i].name, name)) { return &cg->locals[i]; }
  }
  return NULL;
}

/* Class holding the methods of a built-in value type, if the library declares one. */
static Type* cg_value_class(Codegen *cg, Type *t) {
  int k, want;
  if (!t) { return NULL; }
  switch (t->kind) {
    case TYPE_STRING: want = TYPE_STRING; break;
    case TYPE_BOOL: want = TYPE_BOOL; break;
    case TYPE_INT: case TYPE_UINT: case TYPE_NUMBER: want = TYPE_NUMBER; break;
    case TYPE_FUNCTION: want = TYPE_FUNCTION; break;
    default: return NULL;
  }
  for (k = 0; k < cg->nfuncs; k++) {
    Type *o = cg->funcs[k].owner;
    if (o && o->value_of && o->value_of->kind == want) { return o; }
  }
  return NULL;
}

/* `this` of a method is a pointer, except in the classes of the value types. */
static unsigned char cg_this_wtype(Type *owner) {
  return owner && owner->value_of ? wasm_type_of(owner->value_of) : WASM_I32;
}

static int cg_is_class_ref(Codegen *cg, Node *obj) {
  if (obj->type != NODE_IDENT) { return 0; }
  if (cg_local(cg, obj->as.ident.name)) { return 0; }
  return obj->stype && ((Type*) obj->stype)->kind == TYPE_CLASS;
}

static int cb_count_writes(Node *n, void *ud) {
  String *name = ud;
  Node *t = NULL;
  if (n->type == NODE_ASSIGN) { t = n->as.assign.target; }
  else if (n->type == NODE_UPDATE) { t = n->as.unary.operand; }
  if (t && t->type == NODE_IDENT && string_equal(t->as.ident.name, *name)) { name->size = 0; }
  return 0;
}

static int cg_is_numeric_t(Type *t);

typedef struct { String name; int decls; Node *fn; } KnownScan;

static int cb_known_count(Node *n, void *ud) {
  KnownScan *k = ud;
  switch (n->type) {
    case NODE_VARDECL: if (string_equal(n->as.vardecl.name, k->name)) { k->decls++; } break;
    case NODE_PARAM: if (string_equal(n->as.param.name, k->name)) { k->decls++; } break;
    case NODE_CATCH: if (string_equal(n->as.catch_.name, k->name)) { k->decls++; } break;
    case NODE_FUNCTION: if (string_equal(n->as.function.name, k->name)) { k->decls++; } break;
    default: break;
  }
  return 0;
}

/* The calls of a variable that only holds a function literal are typed by what the literal returns, when that is a number: they are
** written as the literal's body, and a call that is not written that way converts the value it gets back. */
static int cb_known_type(Node *n, void *ud) {
  KnownScan *k = ud;
  if (n->type == NODE_CALL && n->as.call.callee->type == NODE_IDENT && string_equal(n->as.call.callee->as.ident.name, k->name) &&
      n->as.call.args.count == k->fn->as.function.params.count) { n->stype = k->fn->rtype; n->known_call = 1; }
  return 0;
}

static void cg_type_known_calls(Codegen *cg, Node *fn, String name) {
  KnownScan k;
  k.name = name;
  k.decls = 0;
  k.fn = fn;
  if (!cg_is_numeric_t((Type*) fn->rtype)) { return; }
  ast_walk(cg->fn_body, cb_known_count, &k);
  if (k.decls == 1) { ast_walk(cg->fn_body, cb_known_type, &k); }
}

/* Whether the body never assigns the variable (its declaration is the only write). */
static int cg_assigned_once(Node *body, String name) {
  String probe = name;
  ast_walk(body, cb_count_writes, &probe);
  return probe.size != 0;
}

static void cg_locals_room(Codegen *cg) {
  if (!cg->locals) {
    cg->clocals = CG_LOCALS_MAX;
    cg->locals = malloc(sizeof(CGLocal) * (size_t) cg->clocals);
  }
  if (cg->nlocals == cg->clocals) {
    fprintf(stderr, "%s: error: too many variables in one function\n", cg->filename);
    exit(EXIT_FAILURE);
  }
}

static int cg_add_local(Codegen *cg, String name, unsigned char wtype, int is_ref, Type *type) {
  int index;
  cg_locals_room(cg);
  index = wasm_add_local(cg->cur, wtype);
  index += cg->nparams;
  cg->locals[cg->nlocals].name = name;
  cg->locals[cg->nlocals].index = index;
  cg->locals[cg->nlocals].wtype = wtype;
  cg->locals[cg->nlocals].is_ref = is_ref;
  cg->locals[cg->nlocals].is_cell = 0;
  cg->locals[cg->nlocals].owns_cell = 0;
  cg->locals[cg->nlocals].nn = 0;
  cg->locals[cg->nlocals].narrow = 0;
  cg->locals[cg->nlocals].is_uint = 0;
  cg->locals[cg->nlocals].known_fn = NULL;
  cg->locals[cg->nlocals].type = type;
  cg->nlocals++;
  return index;
}

/* A variable that lives in a wasm local that already exists (a parameter of a body written at a call). */
static void cg_add_local_at(Codegen *cg, String name, unsigned char wtype, int is_ref, Type *type, int index) {
  CGLocal *l;
  cg_locals_room(cg);
  l = &cg->locals[cg->nlocals++];
  memset(l, 0, sizeof *l);
  l->name = name;
  l->index = index;
  l->wtype = wtype;
  l->is_ref = is_ref;
  l->type = type;
}

static unsigned char cg_var_wtype(Node *d) {
  if (d->stype && !d->as.vardecl.type.size) { return wasm_type_of((Type*) d->stype); }
  if (d->as.vardecl.type.size) { return wasm_type_from_name(d->as.vardecl.type); }
  if (d->as.vardecl.init && d->as.vardecl.init->stype) {
    return wasm_type_of((Type*) d->as.vardecl.init->stype);
  }
  return WASM_I32;
}

static void cg_collect(Codegen *cg, Node *n) {
  int i;
  if (!n) { return; }
  switch (n->type) {
    case NODE_VAR:
      for (i = 0; i < n->as.var.decls.count; i++) {
        Node *d = n->as.var.decls.items[i];
        cg_add_local(cg, d->as.vardecl.name, cg_var_wtype(d),
          is_ref_type((Type*) d->stype), (Type*) d->stype);
      }
      break;
    case NODE_BLOCK:
      for (i = 0; i < n->as.block.stmts.count; i++) { cg_collect(cg, n->as.block.stmts.items[i]); }
      break;
    case NODE_IF:
      cg_collect(cg, n->as.if_.then_);
      cg_collect(cg, n->as.if_.else_);
      break;
    case NODE_LABEL: cg_collect(cg, n->as.label.target); break;
    case NODE_FUNCTION:
      if (n->is_closure && n->as.function.name.size) {
        cg_add_local(cg, n->as.function.name, WASM_I32, 1, &t_func);
      }
      break;
    case NODE_SWITCH:
      for (i = 0; i < n->as.switch_.cases.count; i++) {
        int j;
        Node *c = n->as.switch_.cases.items[i];
        for (j = 0; j < c->as.case_.body.count; j++) { cg_collect(cg, c->as.case_.body.items[j]); }
      }
      break;
    case NODE_WHILE: cg_collect(cg, n->as.while_.body); break;
    case NODE_DO:    cg_collect(cg, n->as.do_.body); break;
    case NODE_FOR:
      cg_collect(cg, n->as.for_.init);
      cg_collect(cg, n->as.for_.body);
      break;
    case NODE_FORIN:
      cg_collect(cg, n->as.forin.decl);
      cg_collect(cg, n->as.forin.body);
      break;
    case NODE_TRY:
      cg_collect(cg, n->as.try_.body);
      {
        int k;
        for (k = 0; k < n->as.try_.catches.count; k++) {
          Node *c = n->as.try_.catches.items[k];
          Type *ct = (Type*) c->stype;
          c->as.catch_.slot = cg_add_local(cg, c->as.catch_.name, wasm_type_of(ct), is_ref_type(ct), ct);
          cg_collect(cg, c->as.catch_.body);
        }
      }
      cg_collect(cg, n->as.try_.finally_);
      break;
    default:
      break;
  }
}

/* An i32 turned into the f64 of the int or uint it holds is noted, so that a use that wants the i32 again can take the conversion back out. */
static void cg_cvt_i32(Codegen *cg, int is_uint) {
  int pos = (int) cg->cur->code.len;
  cg->cvt_pk = cg->li_end == pos ? cg->li_kind : LI_NONE;
  cg->cvt_pp = cg->li_pos;
  cg->cvt_pi = cg->li_idx;
  wasm_buf_u8(&cg->cur->code, is_uint ? 0xB8 : 0xB7);
  cg->li_kind = LI_CVT;
  cg->li_pos = pos;
  cg->li_idx = is_uint;
  cg->li_end = (int) cg->cur->code.len;
}

/* Takes the conversion of the last instruction away when it is one: the i32 under it is left as the value. */
static int cg_drop_cvt(Codegen *cg) {
  if (cg->li_kind != LI_CVT || cg->li_end != (int) cg->cur->code.len) { return 0; }
  cg->cur->code.len = (size_t) cg->li_pos;
  cg->li_kind = cg->cvt_pk;
  cg->li_pos = cg->cvt_pp;
  cg->li_idx = cg->cvt_pi;
  cg->li_end = cg->cvt_pk == LI_NONE ? -1 : (int) cg->cur->code.len;
  return 1;
}

/* The opcode of the comparison that is true when `op` is false, or 0. */
static unsigned char cg_cmp_inverse(unsigned char op) {
  switch (op) {
    case 0x46: return 0x47; case 0x47: return 0x46;
    case 0x48: return 0x4E; case 0x4E: return 0x48;
    case 0x49: return 0x4F; case 0x4F: return 0x49;
    case 0x4A: return 0x4C; case 0x4C: return 0x4A;
    case 0x4B: return 0x4D; case 0x4D: return 0x4B;
    case 0x61: return 0x62; case 0x62: return 0x61;
    case 0x63: return 0x66; case 0x66: return 0x63;
    case 0x64: return 0x65; case 0x65: return 0x64;
    default: return 0;
  }
}

static void cg_op(Codegen *cg, unsigned char op) {
  if (op == 0x1A) { cg_drop_cvt(cg); }
  if ((op == 0x02 || op == 0x03 || op == 0x04 || op == 0x05 || op == 0x0B) && !cg->chk_hold) { cg->nchk = 0; }
  if (op == 0x45 && cg->li_kind == LI_CMP && cg->li_end == (int) cg->cur->code.len) {
    /* not (a < b) is a >= b: the test is turned around instead of negated */
    cg->cur->code.p[cg->li_pos] = cg_cmp_inverse(cg->cur->code.p[cg->li_pos]);
    cg->li_kind = LI_NONE;
    return;
  }
  if (op == 0x1A && cg->li_end == (int) cg->cur->code.len) {
    /* a drop of what the last instruction pushed: it is not needed */
    if (cg->li_kind == LI_GET || cg->li_kind == LI_CONST) { cg->cur->code.len = (size_t) cg->li_pos; cg->li_kind = LI_NONE; return; }
    if (cg->li_kind == LI_TEE) { cg->cur->code.p[cg->li_pos] = 0x21; cg->li_kind = LI_SET; return; }
  }
  wasm_buf_u8(&cg->cur->code, op);
}

/* A target remembers how many finally blocks were open where it was made: a jump to it runs the ones opened since. */
static void cg_push_brk(Codegen *cg, int idx) {
  cg->brk_name[cg->nbrk] = cg->pending_label;
  cg->brk_finally[cg->nbrk] = cg->nfinally;
  cg->brk[cg->nbrk++] = idx;
}

static void cg_push_cont(Codegen *cg, int idx) {
  cg->cont_name[cg->ncont] = cg->pending_label;
  cg->cont_finally[cg->ncont] = cg->nfinally;
  cg->cont[cg->ncont++] = idx;
  cg->pending_label.size = 0;
  cg->pending_label.c_str = NULL;
}

/* The place of the target in its stack (the innermost one without a label), or -1. */
static int cg_find_jump(String *names, int n, String label) {
  int i;
  if (label.size == 0) { return n - 1; }
  for (i = n - 1; i >= 0; i--) {
    if (string_equal(names[i], label)) { return i; }
  }
  return -1;
}

static void cg_block_begin(Codegen *cg, int is_loop) {
  cg->nlabels++;
  cg_op(cg, is_loop ? 0x03 : 0x02);
  cg_op(cg, 0x40);
}

static void cg_block_end(Codegen *cg) {
  cg_op(cg, 0x0B);
  cg->nlabels--;
}

static void cg_if_begin(Codegen *cg) {
  cg->nlabels++;
  cg_op(cg, 0x04);
  cg_op(cg, 0x40);
}

static void cg_br(Codegen *cg, int target_index) {
  int depth = (cg->nlabels - 1) - target_index;
  cg_op(cg, 0x0C);
  wasm_buf_leb(&cg->cur->code, (uint32_t) depth);
}

static void cg_br_if(Codegen *cg, int target_index) {
  int depth = (cg->nlabels - 1) - target_index;
  cg_op(cg, 0x0D);
  wasm_buf_leb(&cg->cur->code, (uint32_t) depth);
}

static void cg_gset(Codegen *cg, int idx) {
  cg_op(cg, 0x24);
  wasm_buf_leb(&cg->cur->code, (uint32_t) idx);
}

static void cg_gget(Codegen *cg, int idx) {
  cg_op(cg, 0x23);
  wasm_buf_leb(&cg->cur->code, (uint32_t) idx);
}

static void cg_get(Codegen *cg, int index);
static void cg_set(Codegen *cg, int index);
static void cg_exc_check(Codegen *cg);
static void cg_emit_finally_from(Codegen *cg, int from);
static void cg_run_finally(Codegen *cg, Node *block);
static void cg_catch_match(Codegen *cg, Type *type);

static void cg_exc_return(Codegen *cg) {
  if (cg->ncatch > 0) { cg_br(cg, cg->catch_stack[cg->ncatch - 1]); }
  else if (cg->cur_is_main) {
    int rf = cg_func_index(cg, NULL, GetStr("__reportUncaught"));
    if (rf >= 0) {
      cg_gget(cg, cg->exc_global);
      cg_set(cg, SCR(cg, vtmp, WASM_I32));
      cg_i32(cg, 0);
      cg_gset(cg, cg->exc_global);
      cg_get(cg, SCR(cg, vtmp, WASM_I32));
      cg_call(cg, rf);
    }
    cg_op(cg, 0x00);
  }
  else {
    if (cg->cur_has_result) {
      if (cg->cur_ret_wtype == WASM_F64) { cg_f64(cg, 0); } else { cg_i32(cg, 0); }
    }
    cg_op(cg, 0x0F);
  }
}

static void cg_exc_check(Codegen *cg) {
  cg->chk_hold++;
  cg_gget(cg, cg->exc_global);
  cg_if_begin(cg);
  cg_exc_return(cg);
  cg_block_end(cg);
  cg->chk_hold--;
}

static int cg_func_index(Codegen *cg, Type *owner, String name);

/* Stack: ref -> ref. Throws a TypeError (via cherry.__nullRef) when it is 0. */
static void cg_null_check(Codegen *cg) {
  int fi = cg_func_index(cg, NULL, GetStr("__nullRef"));
  if (fi < 0) { return; }
  cg->chk_hold++;
  cg_op(cg, 0x22);
  wasm_buf_leb(&cg->cur->code, (uint32_t) SCR(cg, vtmp, WASM_I32));
  cg_op(cg, 0x45);
  cg_if_begin(cg);
  cg_op(cg, 0x10);
  wasm_buf_leb(&cg->cur->code, (uint32_t) fi);
  cg_exc_check(cg);
  cg_block_end(cg);
  cg_op(cg, 0x20);
  wasm_buf_leb(&cg->cur->code, (uint32_t) SCR(cg, vtmp, WASM_I32));
  cg->chk_hold--;
}

static int cg_needs_null_check(Codegen *cg, Node *obj) {
  if (obj && obj->type == NODE_IDENT) {
    CGLocal *l = cg_local(cg, obj->as.ident.name);
    int i;
    if (l && l->nn) { return 0; }
    if (l && !l->is_cell && l->wtype == WASM_I32) {
      /* the same variable, checked a moment ago on the way here, and not assigned since */
      for (i = 0; i < cg->nchk; i++) { if (cg->chk[i] == l->index) { return 0; } }
      if (cg->nchk < 8) { cg->chk[cg->nchk++] = l->index; }
    }
  }
  return obj && obj->type != NODE_THIS && obj->type != NODE_SUPER && obj->type != NODE_NEW &&
         obj->type != NODE_STRING;
}

/* The last instruction written is remembered (what it was, where it starts and ends) so that a few pairs can be written shorter:
** `local.set x; local.get x` is `local.tee x`, and a `drop` right after a get, a constant or a tee is not written at all. */
static void cg_note_ins(Codegen *cg, int kind, int pos, int idx) {
  cg->li_kind = kind;
  cg->li_pos = pos;
  cg->li_idx = idx;
  cg->li_end = (int) cg->cur->code.len;
}

static int cg_last_ins(Codegen *cg, int kind) {
  return cg->li_kind == kind && cg->li_end == (int) cg->cur->code.len;
}

static void cg_get(Codegen *cg, int index) {
  if (cg_last_ins(cg, LI_SET) && cg->li_idx == index) {
    cg->cur->code.p[cg->li_pos] = 0x22;
    cg->li_kind = LI_TEE;
    return;
  }
  {
    int pos = (int) cg->cur->code.len;
    wasm_buf_u8(&cg->cur->code, 0x20);
    wasm_buf_leb(&cg->cur->code, (uint32_t) index);
    cg_note_ins(cg, LI_GET, pos, index);
  }
}

static void cg_unchecked(Codegen *cg, int index) {
  int i;
  for (i = 0; i < cg->nchk; i++) {
    if (cg->chk[i] == index) { cg->chk[i] = cg->chk[--cg->nchk]; return; }
  }
}

static void cg_set(Codegen *cg, int index) {
  cg_unchecked(cg, index);
  int pos = (int) cg->cur->code.len;
  wasm_buf_u8(&cg->cur->code, 0x21);
  wasm_buf_leb(&cg->cur->code, (uint32_t) index);
  cg_note_ins(cg, LI_SET, pos, index);
}

static void cg_tee(Codegen *cg, int index) {
  int pos = (int) cg->cur->code.len;
  cg_unchecked(cg, index);
  wasm_buf_u8(&cg->cur->code, 0x22);
  wasm_buf_leb(&cg->cur->code, (uint32_t) index);
  cg_note_ins(cg, LI_TEE, pos, index);
}

static void cg_i32(Codegen *cg, int value) {
  int pos = (int) cg->cur->code.len;
  wasm_buf_u8(&cg->cur->code, 0x41);
  wasm_buf_sleb(&cg->cur->code, value);
  cg_note_ins(cg, LI_CONST, pos, value);
}

static void cg_f64(Codegen *cg, double value) {
  int pos = (int) cg->cur->code.len;
  wasm_buf_u8(&cg->cur->code, 0x44);
  wasm_buf_f64(&cg->cur->code, value);
  cg_note_ins(cg, LI_CONST, pos, 0);
}

static void cg_coerce_cond(Codegen *cg, unsigned char wt, Node *e);
static void cg_coerce_bool(Codegen *cg, unsigned char wt) {
  if (wt == WASM_F64) {
    /* a number is true unless it is 0 or NaN */
    cg_set(cg, SCR(cg, fmod_a, WASM_F64));
    cg_get(cg, SCR(cg, fmod_a, WASM_F64));
    cg_f64(cg, 0.0);
    cg_op(cg, 0x62);
    cg_get(cg, SCR(cg, fmod_a, WASM_F64));
    cg_get(cg, SCR(cg, fmod_a, WASM_F64));
    cg_op(cg, 0x61);
    cg_op(cg, 0x71);
  }
}

/* Condition coercion: untyped (*) values go through their boxed truthiness. */
static void cg_coerce_cond(Codegen *cg, unsigned char wt, Node *e) {
  Type *t = e ? (Type*) e->stype : NULL;
  if (t && t->kind == TYPE_ANY) { cg_call(cg, cg->import_truthy); return; }
  if (t && t->kind == TYPE_STRING) {
    /* a string is true when it is not null and not empty */
    cg_tee(cg, SCR(cg, vtmp, WASM_I32));
    cg_op(cg, 0x45);
    cg->nlabels++;
    cg_op(cg, 0x04);
    cg_op(cg, WASM_I32);
    cg_i32(cg, 0);
    cg_op(cg, 0x05);
    cg_get(cg, SCR(cg, vtmp, WASM_I32));
    cg_op(cg, 0x2D);
    cg_op(cg, 0);
    cg_op(cg, 0);
    cg_i32(cg, 0);
    cg_op(cg, 0x47);
    cg_block_end(cg);
    return;
  }
  cg_coerce_bool(cg, wt);
}

static void cg_convert(Codegen *cg, unsigned char from, unsigned char to) {
  if (from == to) { return; }
  if (from == WASM_I32 && to == WASM_F64) { cg_op(cg, 0xB7); }
  else if (from == WASM_F64 && to == WASM_I32) { cg_op(cg, 0xAA); }
}


/* f64 -> i32 with ToInt32 semantics: truncate, wrap modulo 2^32, NaN -> 0. */
static void cg_toint32(Codegen *cg) {
  if (cg_drop_cvt(cg)) { return; }
  /* the saturating i64 truncation is exact up to 2^63: past that, take the remainder by 2^32 first (infinity becomes NaN, then 0) */
  cg_tee(cg, SCR(cg, fmod_a, WASM_F64));
  cg_op(cg, 0x99);
  cg_f64(cg, 9223372036854775808.0);
  cg_op(cg, 0x66);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, fmod_a, WASM_F64));
  cg_get(cg, SCR(cg, fmod_a, WASM_F64));
  cg_f64(cg, 4294967296.0);
  cg_op(cg, 0xA3);
  cg_op(cg, 0x9D);
  cg_f64(cg, 4294967296.0);
  cg_op(cg, 0xA2);
  cg_op(cg, 0xA1);
  cg_set(cg, SCR(cg, fmod_a, WASM_F64));
  cg_block_end(cg);
  cg_get(cg, SCR(cg, fmod_a, WASM_F64));
  cg_op(cg, 0xFC);
  cg_op(cg, 0x06);
  cg_op(cg, 0xA7);
}

/* f64 holding an int/uint: wrap to the 32-bit range and back to f64. */
static void cg_wrap_int(Codegen *cg, int is_uint) {
  if (cg_last_ins(cg, LI_CONST) && cg->cur->code.p[cg->li_pos] == 0x44) {
    double v;
    uint32_t u;
    memcpy(&v, cg->cur->code.p + cg->li_pos + 1, sizeof v);
    cg->cur->code.len = (size_t) cg->li_pos;
    cg->li_kind = LI_NONE;
    if (v != v || v == 1.0 / 0.0 || v == -1.0 / 0.0) { u = 0; }
    else { double m = fmod(trunc(v), 4294967296.0); if (m < 0) { m += 4294967296.0; } u = (uint32_t) m; }
    cg_f64(cg, is_uint ? (double) u : (double) (int32_t) u);
    return;
  }
  if (cg->li_kind == LI_CVT && cg->li_end == (int) cg->cur->code.len && cg->li_idx == is_uint) { return; }
  cg_toint32(cg);
  cg_cvt_i32(cg, is_uint);
}

static void cg_fmod(Codegen *cg);

static int cg_is_bitop(TokenType op) {
  return op == TOK_AND || op == TOK_OR || op == TOK_XOR ||
         op == TOK_SHL || op == TOK_SHR || op == TOK_USHR;
}


static unsigned char cg_arith_op(TokenType op, unsigned char wt);

/* Integer arithmetic in i32
** An expression whose value is a whole number (a variable of type int or uint, an integer literal, sums, differences and small multiples of
** those) is computed in i32 when what is wanted is an int: the wrap-around of the i32 operations is the ToInt32 of the exact result. */
static int cg_is_intt(Type *t) { return t && (t->kind == TYPE_INT || t->kind == TYPE_UINT); }
static int cg_is_uintt(Type *t) { return t && t->kind == TYPE_UINT; }

static int cg_int_literal(Node *n, double lo, double hi) {
  double v;
  if (n->type != NODE_NUMBER) { return 0; }
  v = n->as.number.value;
  return v == floor(v) && v >= lo && v <= hi;
}

static int cg_int_exact(Node *n) {
  switch (n->type) {
    case NODE_NUMBER: return cg_int_literal(n, -2147483648.0, 4294967295.0);
    case NODE_IDENT: case NODE_MEMBER: case NODE_INDEX: case NODE_CALL:
      return cg_is_intt((Type*) n->stype);
    case NODE_BINARY:
      if (n->as.binary.op == TOK_ADD || n->as.binary.op == TOK_SUB) { return cg_int_exact(n->as.binary.left) && cg_int_exact(n->as.binary.right); }
      if (n->as.binary.op == TOK_MOD) {
        return cg_int_exact(n->as.binary.left) && cg_int_literal(n->as.binary.right, 1.0, 2147483647.0) && !cg_is_uintt((Type*) n->as.binary.left->stype);
      }
      if (n->as.binary.op == TOK_MUL) {
        Node *a = n->as.binary.left, *b = n->as.binary.right;
        if (cg_int_literal(a, -1048576.0, 1048576.0)) { Node *t = a; a = b; b = t; }
        return cg_int_literal(b, -1048576.0, 1048576.0) && cg_is_intt((Type*) a->stype) && a->type != NODE_BINARY;
      }
      return 0;
    default:
      return 0;
  }
}

static int cg_is_numeric_t(Type *t) { return t && (t->kind == TYPE_INT || t->kind == TYPE_UINT || t->kind == TYPE_NUMBER); }

static int cg_int_cast(Node *n) {
  Node *c = n->as.call.callee;
  return n->type == NODE_CALL && c->type == NODE_IDENT && n->as.call.args.count == 1 &&
         (string_equal_cstr(c->as.ident.name, "int") || string_equal_cstr(c->as.ident.name, "uint")) &&
         cg_int_exact(n->as.call.args.items[0]);
}

/* Whether cg_expr_i writes `n` itself instead of converting the f64 of the general path. */
static int cg_i32_direct(Codegen *cg, Node *n) {
  CGLocal *l;
  switch (n->type) {
    case NODE_NUMBER: return 1;
    case NODE_IDENT:
      l = cg_local(cg, n->as.ident.name);
      return l && l->narrow;
    case NODE_CALL: return cg_int_cast(n);
    case NODE_BINARY:
      if (n->as.binary.op == TOK_ADD || n->as.binary.op == TOK_SUB || n->as.binary.op == TOK_MUL || n->as.binary.op == TOK_MOD) { return cg_int_exact(n); }
      if (cg_is_bitop(n->as.binary.op)) { return cg_is_numeric_t((Type*) n->as.binary.left->stype) && cg_is_numeric_t((Type*) n->as.binary.right->stype); }
      return 0;
    case NODE_UNARY:
      return (n->as.unary.op == TOK_SUB || n->as.unary.op == TOK_BNOT) && cg_is_numeric_t((Type*) n->as.unary.operand->stype);
    default:
      return 0;
  }
}

static int32_t cg_toint32_const(double v) {
  double m;
  if (v != v || v == 1.0 / 0.0 || v == -1.0 / 0.0) { return 0; }
  m = fmod(trunc(v), 4294967296.0);
  if (m < 0) { m += 4294967296.0; }
  return (int32_t) (uint32_t) m;
}

/* The value of the numeric expression `n`, as an int (ToInt32), on the stack as an i32. */
static void cg_expr_i(Codegen *cg, Node *n) {
  CGLocal *l;
  if (!cg_i32_direct(cg, n)) {
    unsigned char wt = cg_expr(cg, n);
    cg_convert(cg, wt, WASM_F64);
    cg_toint32(cg);
    return;
  }
  switch (n->type) {
    case NODE_NUMBER:
      cg_i32(cg, cg_toint32_const(n->as.number.value));
      return;
    case NODE_IDENT:
      l = cg_local(cg, n->as.ident.name);
      cg_get(cg, l->index);
      return;
    case NODE_CALL:
      cg_expr_i(cg, n->as.call.args.items[0]);
      return;
    case NODE_BINARY: {
      TokenType op = n->as.binary.op;
      Node *a = n->as.binary.left, *b = n->as.binary.right;
      if (op == TOK_MUL) {
        if (cg_int_literal(a, -1048576.0, 1048576.0)) { Node *t = a; a = b; b = t; }
        cg_expr_i(cg, a);
        cg_i32(cg, cg_toint32_const(b->as.number.value));
        cg_op(cg, 0x6C);
        return;
      }
      cg_expr_i(cg, a);
      cg_expr_i(cg, b);
      cg_op(cg, op == TOK_MOD ? 0x6F : cg_arith_op(op, WASM_I32));
      return;
    }
    case NODE_UNARY:
      if (n->as.unary.op == TOK_SUB) {
        cg_i32(cg, 0);
        cg_expr_i(cg, n->as.unary.operand);
        cg_op(cg, 0x6B);
      } else {
        cg_expr_i(cg, n->as.unary.operand);
        cg_i32(cg, -1);
        cg_op(cg, 0x73);
      }
      return;
    default:
      return;
  }
}

/* The i32 comparison opcode of a comparison of two ints (or two uints), or 0 when the operands do not allow one. */
static unsigned char cg_int_compare(Node *n) {
  Node *a = n->as.binary.left, *b = n->as.binary.right;
  Type *ta = (Type*) a->stype, *tb = (Type*) b->stype;
  int uns;
  if (!cg_int_exact(a) || !cg_int_exact(b)) { return 0; }
  if (cg_is_intt(ta) && cg_is_intt(tb)) {
    if (ta->kind != tb->kind) { return 0; }
    uns = ta->kind == TYPE_UINT;
  } else if (cg_is_intt(ta) && cg_int_literal(b, ta->kind == TYPE_UINT ? 0.0 : -2147483648.0, ta->kind == TYPE_UINT ? 4294967295.0 : 2147483647.0)) {
    uns = ta->kind == TYPE_UINT;
  } else if (cg_is_intt(tb) && cg_int_literal(a, tb->kind == TYPE_UINT ? 0.0 : -2147483648.0, tb->kind == TYPE_UINT ? 4294967295.0 : 2147483647.0)) {
    uns = tb->kind == TYPE_UINT;
  } else {
    return 0;
  }
  switch (n->as.binary.op) {
    case TOK_EQ: case TOK_SEQ: return 0x46;
    case TOK_NE: case TOK_SNE: return 0x47;
    case TOK_LT: return uns ? 0x49 : 0x48;
    case TOK_GT: return uns ? 0x4B : 0x4A;
    case TOK_LE: return uns ? 0x4D : 0x4C;
    case TOK_GE: return uns ? 0x4F : 0x4E;
    default: return 0;
  }
}

static unsigned char cg_box_raw(Codegen *cg, Type *from) {
  switch (from ? from->kind : TYPE_ANY) {
    case TYPE_BOOL:
      cg_i32(cg, 1);
      cg_call(cg, cg->import_box_ref);
      return WASM_I32;
    case TYPE_INT: case TYPE_UINT: case TYPE_NUMBER:
      cg_call(cg, cg->import_box_f64);
      return WASM_I32;
    case TYPE_STRING: {
      /* a null string is the null of an untyped value */
      int t = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
      cg_set(cg, t);
      cg_get(cg, t);
      cg_op(cg, 0x45);
      cg_if_begin(cg);
      cg->cur->code.p[cg->cur->code.len - 1] = WASM_I32;
      cg_i32(cg, 0);
      cg_i32(cg, 4);
      cg_call(cg, cg->import_box_ref);
      cg_op(cg, 0x05);
      cg_get(cg, t);
      cg_i32(cg, 2);
      cg_call(cg, cg->import_box_ref);
      cg_block_end(cg);
      return WASM_I32;
    }
    case TYPE_NULL:
      cg_i32(cg, 4);
      cg_call(cg, cg->import_box_ref);
      return WASM_I32;
    default:
      cg_i32(cg, 3);
      cg_call(cg, cg->import_box_ref);
      return WASM_I32;
  }
}

static void cg_note(Codegen *cg, Type *t);

static unsigned char cg_box(Codegen *cg, Type *from) {
  unsigned char r = cg_box_raw(cg, from);
  cg_note(cg, &t_any);
  return r;
}

static unsigned char cg_unbox(Codegen *cg, Type *to) {
  switch (to ? to->kind : TYPE_ANY) {
    case TYPE_BOOL:
      cg_call(cg, cg->import_truthy);
      return WASM_I32;
    case TYPE_INT: case TYPE_UINT: case TYPE_NUMBER:
      cg_call(cg, cg->import_unbox_f64);
      if (to && to->kind != TYPE_NUMBER) { cg_wrap_int(cg, to->kind == TYPE_UINT); }
      return WASM_F64;
    case TYPE_STRING:
      cg_call(cg, cg->import_str_of_box);
      return WASM_I32;
    case TYPE_CLASS: case TYPE_OBJECT:
    case TYPE_ARRAY: case TYPE_FUNCTION:
      cg_call(cg, cg->import_unbox_ref);
      return WASM_I32;
    default:
      return WASM_I32;
  }
}

static unsigned char cg_coerce_to(Codegen *cg, Type *from, Type *to) {
  if (!to) { return wasm_type_of(from); }
  if (from == to) { return wasm_type_of(to); }
  if (to->kind == TYPE_ANY) {
    if (from && from->kind == TYPE_UNKNOWN) { return WASM_I32; }
    if (from && (from->kind == TYPE_CLASS || from->kind == TYPE_OBJECT ||
        from->kind == TYPE_ARRAY || from->kind == TYPE_FUNCTION)) {
      /* a reference that is null is the null of an untyped value (whose empty reference is undefined) */
      int t = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
      cg_tee(cg, t);
      cg_op(cg, 0x45);
      cg_if_begin(cg);
      cg->cur->code.p[cg->cur->code.len - 1] = WASM_I32;
      cg_i32(cg, 0);
      cg_i32(cg, 4);
      cg_call(cg, cg->import_box_ref);
      cg_note(cg, &t_any);
      cg_op(cg, 0x05);
      cg_get(cg, t);
      cg_block_end(cg);
      return WASM_I32;
    }
    return cg_box(cg, from);
  }
  if ((to->kind == TYPE_OBJECT || to == g_object_type) && from && (from->kind == TYPE_STRING || from->kind == TYPE_BOOL ||
      from->kind == TYPE_INT || from->kind == TYPE_UINT || from->kind == TYPE_NUMBER)) {
    /* every value is an Object: a string, a number or a boolean travels boxed, as in a * */
    return cg_box(cg, from);
  }
  if (from && from->kind == TYPE_ANY) { return cg_unbox(cg, to); }
  cg_convert(cg, wasm_type_of(from), wasm_type_of(to));
  if (from && wasm_type_of(from) == WASM_F64 &&
      (to->kind == TYPE_INT || to->kind == TYPE_UINT)) {
    cg_wrap_int(cg, to->kind == TYPE_UINT);
  }
  return wasm_type_of(to);
}

/* Natives that are plain wasm instructions: no host import, the call site emits them. */
#define CG_INTRINSIC_BASE 0x40000000
typedef enum {
  INTR_ABS, INTR_SQRT, INTR_FLOOR, INTR_CEIL, INTR_ROUND, INTR_MIN, INTR_MAX,
  INTR_LOAD_F64, INTR_STORE_F64, INTR_LOAD_I32, INTR_STORE_I32, INTR_LOAD_PTR, INTR_STORE_PTR,
  INTR_LOAD_U8, INTR_STORE_U8, INTR_COPY, INTR_STR_ADDR, INTR_ADDR_STR,
  INTR_FILL, INTR_PAGES, INTR_GROW, INTR_ANY_ADDR, INTR_ADDR_ANY, INTR_DESTROY, INTR_OBJ_ADDR, INTR_ADDR_OBJ, INTR_LOAD_F32, INTR_STORE_F32,
  INTR_COUNT
} Intrinsic;

static const char *const intrinsic_names[INTR_COUNT] = {
  "abs", "sqrt", "floor", "ceil", "round", "__min", "__max",
  "__memLoadF64", "__memStoreF64", "__memLoadI32", "__memStoreI32", "__memLoadPtr", "__memStorePtr",
  "__memLoadU8", "__memStoreU8", "__memCopy", "__strAddr", "__addrStr",
  "__memFill", "__memPages", "__memGrow", "__anyAddr", "__addrAny", "__destroy", "__objAddr", "__addrObj", "__memLoadF32", "__memStoreF32"
};

static int cg_intrinsic_id(String name) {
  int i;
  for (i = 0; i < INTR_COUNT; i++) { if (string_equal_cstr(name, intrinsic_names[i])) { return i; } }
  return -1;
}

/* What each argument of an intrinsic is when it is written: i is an int in i32, f a Number in f64, p a reference or untyped value. */
static const char *const intrinsic_args[INTR_COUNT] = {
  "f", "f", "f", "f", "f", "ff", "ff",
  "i", "if", "i", "ii", "i", "ip",
  "i", "ii", "iii", "p", "i",
  "iii", "", "i", "p", "i", "i", "p", "i", "i", "if"
};

/* The arguments are already on the stack as the instruction wants them. */
static void cg_intrinsic(Codegen *cg, Intrinsic id) {
  switch (id) {
    case INTR_ABS: cg_op(cg, 0x99); break;
    case INTR_SQRT: cg_op(cg, 0x9F); break;
    case INTR_FLOOR: cg_op(cg, 0x9C); break;
    case INTR_CEIL: cg_op(cg, 0x9B); break;
    case INTR_ROUND: cg_f64(cg, 0.5); cg_op(cg, 0xA0); cg_op(cg, 0x9C); break;
    case INTR_MIN: cg_op(cg, 0xA4); break;
    case INTR_MAX: cg_op(cg, 0xA5); break;
    case INTR_LOAD_F64: cg_load(cg, 0x2B, 0, 3); break;
    case INTR_LOAD_I32: cg_load(cg, 0x28, 0, 2); cg_cvt_i32(cg, 1); break;
    case INTR_LOAD_PTR: cg_load(cg, 0x28, 0, 2); break;
    case INTR_STORE_F64: cg_store(cg, 0x39, 0, 3); break;
    case INTR_STORE_I32: case INTR_STORE_PTR: cg_store(cg, 0x36, 0, 2); break;
    case INTR_LOAD_U8: cg_load(cg, 0x2D, 0, 0); cg_cvt_i32(cg, 1); break;
    case INTR_STORE_U8: cg_store(cg, 0x3A, 0, 0); break;
    case INTR_COPY:
      cg_op(cg, 0xFC);
      cg_op(cg, 0x0A);
      cg_op(cg, 0x00);
      cg_op(cg, 0x00);
      break;
    case INTR_FILL:
      cg_op(cg, 0xFC);
      cg_op(cg, 0x0B);
      cg_op(cg, 0x00);
      break;
    case INTR_PAGES: cg_op(cg, 0x3F); cg_op(cg, 0x00); cg_cvt_i32(cg, 1); break;
    case INTR_GROW: cg_op(cg, 0x40); cg_op(cg, 0x00); cg_cvt_i32(cg, 0); break;
    case INTR_LOAD_F32: cg_load(cg, 0x2A, 0, 2); cg_op(cg, 0xBB); break;
    case INTR_STORE_F32: cg_op(cg, 0xB6); cg_store(cg, 0x38, 0, 2); break;
    case INTR_STR_ADDR: case INTR_ANY_ADDR: case INTR_OBJ_ADDR: cg_cvt_i32(cg, 1); break;
    case INTR_ADDR_ANY: case INTR_ADDR_OBJ: case INTR_ADDR_STR: break;
    case INTR_DESTROY: cg_op(cg, 0x10); wasm_buf_leb(&cg->cur->code, (uint32_t) cg->destroy_fn); break;
    default: break;
  }
}
