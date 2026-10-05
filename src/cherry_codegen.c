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

#include <stdio.h>
#include <string.h>

typedef struct Cherry_TargetCallback {
  const char *method;
} Cherry_TargetCallback;

typedef struct Cherry_Target {
  const char *base_class;
  const char *dispatcher_export;
  const Cherry_TargetCallback *callbacks;
  size_t callback_count;
} Cherry_Target;

#define CG_PAGE_BYTES 0x10000
#define CG_DATA_BASE  0x100

typedef struct CGLocal {
  String name;
  int index;
  unsigned char wtype;
  int is_ref;
  Type *type;
} CGLocal;

typedef struct CGString {
  String value;
  int offset;
} CGString;

typedef struct CGFunc {
  String name;
  Type *owner;
  Node *decl;
  int index;
  int is_lib;
} CGFunc;

typedef struct CGGroup {
  Node **tests;
  int ntests;
  NodeList body;
  int is_default;
} CGGroup;

typedef struct Codegen {
  Arena *arena;
  const char *filename;
  Wasm wasm;
  int import_trace;
  int import_trace_num;
  int import_strlen;
  int import_alloc;
  int import_retain;
  int import_release;
  int import_gc_free;
  int import_concat;
  int import_numstr;
  int import_str_of_box;
  int import_box_f64;
  int import_box_ref;
  int import_box_tag;
  int import_unbox_f64;
  int import_unbox_ref;
  CGLocal *locals;
  int nlocals;
  int clocals;
  int nparams;
  CGString *strings;
  int nstrings;
  int cstrings;
  CGFunc *funcs;
  int nfuncs;
  int cfuncs;
  int main_index;
  Type *self;
  Type *cur_ret;
  int scratch;
  int scratch2;
  int scratch_f;
  int vtmp;
  int vtmp2;
  int obj_tmp;
  int rel_tmp;
  int exc_global;
  int catch_stack[64];
  int ncatch;
  Node *finally_stack[64];
  int nfinally;
  int cur_has_result;
  int cur_is_main;
  unsigned char cur_ret_wtype;
  int labels[256];
  int nlabels;
  int brk[64];
  int nbrk;
  int cont[64];
  int ncont;
  int data_next;
  WasmFunc *cur;
  int errors;
} Codegen;

static int cg_stmt(Codegen *cg, Node *n);
static unsigned char cg_expr(Codegen *cg, Node *n);
static void cg_release_locals(Codegen *cg, int from);
static int cg_func_index(Codegen *cg, Type *owner, String name);
static void cg_register(Codegen *cg, Type *owner, String name, Node *decl, int is_lib);
static void cg_call(Codegen *cg, int func_index);
static void cg_i32(Codegen *cg, int value);
static void cg_f64(Codegen *cg, double value);
static unsigned char cg_coerce_to(Codegen *cg, Type *from, Type *to);
static unsigned char cg_box(Codegen *cg, Type *from);
static unsigned char cg_unbox(Codegen *cg, Type *to);
static Node* cg_func_decl(Codegen *cg, int index);
static unsigned char cg_call_typed(Codegen *cg, int fi, Type *ret_type);
static unsigned char cg_dyn_call(Codegen *cg, Node *obj, NodeList *args, Method *m);
static void cg_emit_args(Codegen *cg, NodeList *args, Node *decl);
static void cg_release_value(Codegen *cg, Type *t);
static void cg_switch_emit(Codegen *cg, CGGroup *g, int n, int i, int disc, unsigned char wt);

static void cg_error(Codegen *cg, Node *n, const char *msg) {
  fprintf(stderr, "%s:%d: error: %s\n", cg->filename, n ? n->line : 0, msg);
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
  off = cg->data_next;
  wasm_add_data(&cg->wasm, off, buf, s.size + 1);
  cg->data_next = (off + (int) s.size + 1 + 3) & ~3;
  cg->strings[cg->nstrings].value = s;
  cg->strings[cg->nstrings].offset = off;
  cg->nstrings++;
  return off;
}

static CGLocal* cg_local(Codegen *cg, String name) {
  int i;
  for (i = cg->nlocals - 1; i >= 0; i--) {
    if (string_equal(cg->locals[i].name, name)) { return &cg->locals[i]; }
  }
  return NULL;
}

static int cg_is_class_ref(Codegen *cg, Node *obj) {
  if (obj->type != NODE_IDENT) { return 0; }
  if (cg_local(cg, obj->as.ident.name)) { return 0; }
  return obj->stype && ((Type*) obj->stype)->kind == TYPE_CLASS;
}

static int cg_add_local(Codegen *cg, String name, unsigned char wtype, int is_ref, Type *type) {
  int index;
  if (cg->nlocals == cg->clocals) {
    cg->clocals = cg->clocals ? cg->clocals * 2 : 8;
    cg->locals = realloc(cg->locals, sizeof(CGLocal) * (size_t) cg->clocals);
  }
  index = wasm_add_local(cg->cur, wtype);
  index += cg->nparams;
  cg->locals[cg->nlocals].name = name;
  cg->locals[cg->nlocals].index = index;
  cg->locals[cg->nlocals].wtype = wtype;
  cg->locals[cg->nlocals].is_ref = is_ref;
  cg->locals[cg->nlocals].type = type;
  cg->nlocals++;
  return index;
}

static unsigned char cg_var_wtype(Node *d) {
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
          cg_add_local(cg, c->as.catch_.name, wasm_type_of(ct), is_ref_type(ct), ct);
          cg_collect(cg, c->as.catch_.body);
        }
      }
      cg_collect(cg, n->as.try_.finally_);
      break;
    default:
      break;
  }
}

static void cg_op(Codegen *cg, unsigned char op) {
  wasm_buf_u8(&cg->cur->code, op);
}

static void cg_block_begin(Codegen *cg, int is_loop) {
  cg->labels[cg->nlabels++] = is_loop ? 1 : 0;
  cg_op(cg, is_loop ? 0x03 : 0x02);
  cg_op(cg, 0x40);
}

static void cg_block_end(Codegen *cg) {
  cg_op(cg, 0x0B);
  cg->nlabels--;
}

static void cg_if_begin(Codegen *cg) {
  cg->labels[cg->nlabels++] = 0;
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

static void cg_exc_check(Codegen *cg);
static void cg_emit_finally_from(Codegen *cg, int from);
static void cg_catch_match(Codegen *cg, Type *type);

static void cg_exc_return(Codegen *cg) {
  if (cg->ncatch > 0) { cg_br(cg, cg->catch_stack[cg->ncatch - 1]); }
  else if (cg->cur_is_main) { cg_op(cg, 0x00); }
  else {
    if (cg->cur_has_result) {
      if (cg->cur_ret_wtype == WASM_F64) { cg_f64(cg, 0); } else { cg_i32(cg, 0); }
    }
    cg_op(cg, 0x0F);
  }
}

static void cg_exc_check(Codegen *cg) {
  cg_gget(cg, cg->exc_global);
  cg_if_begin(cg);
  cg_exc_return(cg);
  cg_block_end(cg);
}

static void cg_get(Codegen *cg, int index) {
  wasm_buf_u8(&cg->cur->code, 0x20);
  wasm_buf_leb(&cg->cur->code, (uint32_t) index);
}

static void cg_set(Codegen *cg, int index) {
  wasm_buf_u8(&cg->cur->code, 0x21);
  wasm_buf_leb(&cg->cur->code, (uint32_t) index);
}

static void cg_tee(Codegen *cg, int index) {
  wasm_buf_u8(&cg->cur->code, 0x22);
  wasm_buf_leb(&cg->cur->code, (uint32_t) index);
}

static void cg_i32(Codegen *cg, int value) {
  wasm_buf_u8(&cg->cur->code, 0x41);
  wasm_buf_sleb(&cg->cur->code, value);
}

static void cg_f64(Codegen *cg, double value) {
  wasm_buf_u8(&cg->cur->code, 0x44);
  wasm_buf_f64(&cg->cur->code, value);
}

static void cg_coerce_bool(Codegen *cg, unsigned char wt) {
  if (wt == WASM_F64) {
    cg_f64(cg, 0.0);
    cg_op(cg, 0x62);
  }
}

static void cg_convert(Codegen *cg, unsigned char from, unsigned char to) {
  if (from == to) { return; }
  if (from == WASM_I32 && to == WASM_F64) { cg_op(cg, 0xB7); }
  else if (from == WASM_F64 && to == WASM_I32) { cg_op(cg, 0xAA); }
}


static unsigned char cg_box(Codegen *cg, Type *from) {
  switch (from ? from->kind : TYPE_ANY) {
    case TYPE_BOOL:
      cg_i32(cg, 1);
      cg_call(cg, cg->import_box_ref);
      return WASM_I32;
    case TYPE_INT: case TYPE_UINT: case TYPE_NUMBER:
      cg_call(cg, cg->import_box_f64);
      return WASM_I32;
    case TYPE_STRING:
      cg_i32(cg, 2);
      cg_call(cg, cg->import_box_ref);
      return WASM_I32;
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

static unsigned char cg_unbox(Codegen *cg, Type *to) {
  switch (to ? to->kind : TYPE_ANY) {
    case TYPE_BOOL:
      cg_call(cg, cg->import_unbox_f64);
      cg_convert(cg, WASM_F64, WASM_I32);
      return WASM_I32;
    case TYPE_INT: case TYPE_UINT: case TYPE_NUMBER:
      cg_call(cg, cg->import_unbox_f64);
      return WASM_F64;
    case TYPE_STRING: case TYPE_CLASS: case TYPE_OBJECT:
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
    if (from && (from->kind == TYPE_CLASS || from->kind == TYPE_OBJECT ||
        from->kind == TYPE_ARRAY || from->kind == TYPE_FUNCTION)) {
      return wasm_type_of(from);
    }
    return cg_box(cg, from);
  }
  if (from && from->kind == TYPE_ANY) { return cg_unbox(cg, to); }
  cg_convert(cg, wasm_type_of(from), wasm_type_of(to));
  return wasm_type_of(to);
}

static void cg_call(Codegen *cg, int func_index) {
  wasm_buf_u8(&cg->cur->code, 0x10);
  wasm_buf_leb(&cg->cur->code, (uint32_t) func_index);
}

static void cg_load(Codegen *cg, unsigned char op, int offset, int align) {
  cg_op(cg, op);
  wasm_buf_leb(&cg->cur->code, (uint32_t) align);
  wasm_buf_leb(&cg->cur->code, (uint32_t) offset);
}

static void cg_store(Codegen *cg, unsigned char op, int offset, int align) {
  cg_op(cg, op);
  wasm_buf_leb(&cg->cur->code, (uint32_t) align);
  wasm_buf_leb(&cg->cur->code, (uint32_t) offset);
}

static void cg_field_load(Codegen *cg, Type *ft, int offset) {
  if (wasm_type_of(ft) == WASM_F64) { cg_load(cg, 0x2B, offset, 3); }
  else { cg_load(cg, 0x28, offset, 2); }
}

static void cg_field_store(Codegen *cg, Type *ft, int offset) {
  if (wasm_type_of(ft) == WASM_F64) { cg_store(cg, 0x39, offset, 3); }
  else { cg_store(cg, 0x36, offset, 2); }
}

static void cg_retain(Codegen *cg) {
  cg_call(cg, cg->import_retain);
}

static unsigned char cg_cmp_op(TokenType op, unsigned char wt) {
  int eq = (op == TOK_EQ || op == TOK_SEQ);
  int ne = (op == TOK_NE || op == TOK_SNE);
  if (wt == WASM_F64) {
    if (eq) { return 0x61; }
    if (ne) { return 0x62; }
    if (op == TOK_LT) { return 0x63; }
    if (op == TOK_GT) { return 0x64; }
    if (op == TOK_LE) { return 0x65; }
    return 0x66;
  }
  if (eq) { return 0x46; }
  if (ne) { return 0x47; }
  if (op == TOK_LT) { return 0x48; }
  if (op == TOK_GT) { return 0x4A; }
  if (op == TOK_LE) { return 0x4C; }
  return 0x4E;
}

static TokenType cg_compound_op(TokenType t) {
  switch (t) {
    case TOK_ADD_ASSIGN: return TOK_ADD;
    case TOK_SUB_ASSIGN: return TOK_SUB;
    case TOK_MUL_ASSIGN: return TOK_MUL;
    case TOK_DIV_ASSIGN: return TOK_DIV;
    case TOK_MOD_ASSIGN: return TOK_MOD;
    case TOK_SHL_ASSIGN: return TOK_SHL;
    case TOK_SHR_ASSIGN: return TOK_SHR;
    case TOK_USHR_ASSIGN: return TOK_USHR;
    case TOK_AND_ASSIGN: return TOK_AND;
    case TOK_OR_ASSIGN: return TOK_OR;
    case TOK_XOR_ASSIGN: return TOK_XOR;
    default: return t;
  }
}

static unsigned char cg_arith_op(TokenType op, unsigned char wt) {
  if (wt == WASM_F64) {
    if (op == TOK_ADD) { return 0xA0; }
    if (op == TOK_SUB) { return 0xA1; }
    if (op == TOK_MUL) { return 0xA2; }
    return 0xA3;
  }
  if (op == TOK_ADD) { return 0x6A; }
  if (op == TOK_SUB) { return 0x6B; }
  if (op == TOK_MUL) { return 0x6C; }
  if (op == TOK_DIV) { return 0x6D; }
  if (op == TOK_AND) { return 0x71; }
  if (op == TOK_OR)  { return 0x72; }
  if (op == TOK_XOR) { return 0x73; }
  if (op == TOK_SHL) { return 0x74; }
  if (op == TOK_SHR) { return 0x75; }
  return 0x76;
}

static unsigned char cg_combine(Codegen *cg, Type *target, Type *vtype, TokenType bop,
    unsigned char wt, int compound) {
  if (!compound) { return cg_coerce_to(cg, vtype, target); }
  if (target && target->kind == TYPE_STRING && bop == TOK_ADD) {
    if (wt == WASM_F64) { cg_call(cg, cg->import_numstr); }
    cg_call(cg, cg->import_concat);
    return WASM_I32;
  }
  cg_convert(cg, wt, wasm_type_of(target));
  cg_op(cg, cg_arith_op(bop, wasm_type_of(target)));
  return wasm_type_of(target);
}

static int cg_is_cmp(TokenType op) {
  switch (op) {
    case TOK_EQ: case TOK_NE: case TOK_SEQ: case TOK_SNE:
    case TOK_LT: case TOK_GT: case TOK_LE: case TOK_GE:
      return 1;
    default:
      return 0;
  }
}

static void cg_is_check(Codegen *cg, Type *ct) {
  int first = 1;
  int i, j;
  for (i = 0; i < cg->nfuncs; i++) {
    Type *o = cg->funcs[i].owner;
    if (!o || !class_is_a(o, ct)) { continue; }
    for (j = 0; j < i; j++) { if (cg->funcs[j].owner == o) { break; } }
    if (j < i) { continue; }
    cg_get(cg, cg->vtmp2);
    cg_load(cg, 0x28, 4, 2);
    cg_i32(cg, o->info ? o->info->id : 0);
    cg_op(cg, 0x46);
    if (!first) { cg_op(cg, 0x72); }
    first = 0;
  }
  if (first) { cg_i32(cg, 0); }
}

static unsigned char cg_expr(Codegen *cg, Node *n) {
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
        cg_get(cg, l->index);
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
      cg_error(cg, n, "use of unresolved identifier in codegen");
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
        if (sf && sf->global_index >= 0) {
          int tmp = wasm_type_of(sf->type) == WASM_F64 ? cg->scratch_f : cg->scratch2;
          if (compound) {
            cg_op(cg, 0x23);
            wasm_buf_leb(&cg->cur->code, (uint32_t) sf->global_index);
          }
          wt = cg_expr(cg, n->as.assign.value);
          cg_combine(cg, sf->type, (Type*) n->as.assign.value->stype, bop, wt, compound);
          cg_set(cg, tmp);
          cg_get(cg, tmp);
          cg_op(cg, 0x24);
          wasm_buf_leb(&cg->cur->code, (uint32_t) sf->global_index);
          cg_get(cg, tmp);
          return wasm_type_of(sf->type);
        }
      }
      if (target->type == NODE_IDENT) {
        CGLocal *l = cg_local(cg, target->as.ident.name);
        if (l) {
          Type *lt = (Type*) target->stype;
          if (compound) { cg_get(cg, l->index); }
          wt = cg_expr(cg, n->as.assign.value);
          cg_combine(cg, lt, (Type*) n->as.assign.value->stype, bop, wt, compound);
          if (is_ref_type(lt)) {
            cg_get(cg, l->index);
            cg_release_value(cg, lt);
            cg_retain(cg);
          }
          cg_tee(cg, l->index);
          return l->wtype;
        }
        if (cg->self) {
          Field *f = class_find_field(cg->self, target->as.ident.name);
          if (f && f->global_index >= 0) {
            int tmp = wasm_type_of(f->type) == WASM_F64 ? cg->scratch_f : cg->scratch2;
            if (compound) {
              cg_op(cg, 0x23);
              wasm_buf_leb(&cg->cur->code, (uint32_t) f->global_index);
            }
            wt = cg_expr(cg, n->as.assign.value);
            cg_combine(cg, f->type, (Type*) n->as.assign.value->stype, bop, wt, compound);
            cg_set(cg, tmp);
            cg_get(cg, tmp);
            cg_op(cg, 0x24);
            wasm_buf_leb(&cg->cur->code, (uint32_t) f->global_index);
            cg_get(cg, tmp);
            return wasm_type_of(f->type);
          }
          if (f) {
            CGLocal *t = cg_local(cg, GetStr("this"));
            int tmp = wasm_type_of(f->type) == WASM_F64 ? cg->scratch_f : cg->scratch2;
            if (t) { cg_get(cg, t->index); } else { cg_i32(cg, 0); }
            cg_set(cg, cg->obj_tmp);
            if (!compound && is_ref_type(f->type)) {
              cg_expr(cg, n->as.assign.value);
              cg_set(cg, cg->vtmp2);
            cg_get(cg, cg->obj_tmp);
            cg_field_load(cg, f->type, 12 + f->offset);
            cg_release_value(cg, f->type);
            cg_get(cg, cg->vtmp2);
            cg_call(cg, cg->import_retain);
              cg_op(cg, 0x1A);
              cg_get(cg, cg->obj_tmp);
              cg_get(cg, cg->vtmp2);
              cg_field_store(cg, f->type, 12 + f->offset);
              cg_get(cg, cg->vtmp2);
              return wasm_type_of(f->type);
            }
            if (compound) { cg_get(cg, cg->obj_tmp); cg_field_load(cg, f->type, 12 + f->offset); }
            wt = cg_expr(cg, n->as.assign.value);
            cg_combine(cg, f->type, (Type*) n->as.assign.value->stype, bop, wt, compound);
            cg_set(cg, tmp);
            cg_get(cg, cg->obj_tmp);
            cg_get(cg, tmp);
            cg_field_store(cg, f->type, 12 + f->offset);
            cg_get(cg, tmp);
            return wasm_type_of(f->type);
          }
        }
        cg_error(cg, n, "assignment to unresolved identifier");
        cg_i32(cg, 0);
        return WASM_I32;
      }
      if (target->type == NODE_MEMBER) {
        Type *ot = (Type*) target->as.member.obj->stype;
        Field *f = class_find_field(ot, target->as.member.name);
        int tmp;
        if (!f) {
          Method *s = class_find_accessor(ot, target->as.member.name, MOD_SET);
          if (s && s->func_index >= 0) {
            tmp = wasm_type_of(s->decl->as.function.params.items[0]->stype) == WASM_F64
              ? cg->scratch_f : cg->scratch2;
            wt = cg_expr(cg, n->as.assign.value);
            cg_set(cg, tmp);
            cg_expr(cg, target->as.member.obj);
            cg_get(cg, tmp);
            cg_call(cg, s->func_index);
            cg_get(cg, tmp);
            return wt;
          }
          {
            Method *sk = class_find_method(ot, GetStr("__setKey"));
            if (sk) {
              int fi = cg_func_index(cg, ot, GetStr("__setKey"));
              tmp = cg->scratch2;
              wt = cg_expr(cg, n->as.assign.value);
              if (sk->decl->as.function.params.count > 1) {
                wt = cg_coerce_to(cg, (Type*) n->as.assign.value->stype,
                  (Type*) sk->decl->as.function.params.items[1]->stype);
              }
              cg_set(cg, tmp);
              cg_expr(cg, target->as.member.obj);
              cg_i32(cg, cg_string(cg, target->as.member.name));
              cg_get(cg, tmp);
              cg_call(cg, fi);
              cg_get(cg, tmp);
              return WASM_I32;
            }
          }
          cg_error(cg, n, "assignment to unknown field");
          cg_i32(cg, 0);
          return WASM_I32;
        }
        if (!compound && is_ref_type(f->type)) {
          cg_expr(cg, target->as.member.obj);
          cg_set(cg, cg->obj_tmp);
          cg_expr(cg, n->as.assign.value);
          cg_set(cg, cg->scratch2);
          cg_get(cg, cg->obj_tmp);
          cg_field_load(cg, f->type, 12 + f->offset);
          cg_release_value(cg, f->type);
          cg_get(cg, cg->scratch2);
          cg_call(cg, cg->import_retain);
          cg_op(cg, 0x1A);
          cg_get(cg, cg->obj_tmp);
          cg_get(cg, cg->scratch2);
          cg_field_store(cg, f->type, 12 + f->offset);
          cg_get(cg, cg->scratch2);
          return wasm_type_of(f->type);
        }
        tmp = wasm_type_of(f->type) == WASM_F64 ? cg->scratch_f : cg->scratch2;
        cg_expr(cg, target->as.member.obj);
        cg_set(cg, cg->obj_tmp);
        if (compound) { cg_get(cg, cg->obj_tmp); cg_field_load(cg, f->type, 12 + f->offset); }
        wt = cg_expr(cg, n->as.assign.value);
        cg_combine(cg, f->type, (Type*) n->as.assign.value->stype, bop, wt, compound);
        cg_set(cg, tmp);
        cg_get(cg, cg->obj_tmp);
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
        if (fi < 0) { cg_error(cg, n, "index assignment requires a set method"); cg_i32(cg, 0); return WASM_I32; }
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
        tmp = (wt == WASM_F64) ? cg->scratch_f : cg->scratch2;
        cg_set(cg, tmp);
        cg_get(cg, tmp);
        cg_call(cg, fi);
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
      if (n->as.binary.op == TOK_IS || n->as.binary.op == TOK_INSTANCEOF) {
        Type *ct = (Type*) n->as.binary.right->stype;
        cg_expr(cg, n->as.binary.left);
        cg_set(cg, cg->vtmp2);
        cg_is_check(cg, ct);
        return WASM_I32;
      }
      if (n->as.binary.op == TOK_AS) {
        Type *ct = (Type*) n->as.binary.right->stype;
        cg_expr(cg, n->as.binary.left);
        cg_set(cg, cg->vtmp2);
        cg_get(cg, cg->vtmp2);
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
          if (ltp && ltp->kind == TYPE_ANY) { cg_call(cg, cg->import_str_of_box); }
          else if (lt == WASM_F64) { cg_call(cg, cg->import_numstr); }
          cg_expr(cg, n->as.binary.right);
          if (rtp && rtp->kind == TYPE_ANY) { cg_call(cg, cg->import_str_of_box); }
          else if (rt == WASM_F64) { cg_call(cg, cg->import_numstr); }
        }
        cg_call(cg, cg->import_concat);
        return WASM_I32;
      }
      cg_expr(cg, n->as.binary.left);
      {
        Type *t = (Type*) n->as.binary.left->stype;
        if (t && t->kind == TYPE_ANY) { cg_call(cg, cg->import_unbox_f64); lt = WASM_F64; wt = WASM_F64; }
      }
      cg_convert(cg, lt, wt);
      cg_expr(cg, n->as.binary.right);
      {
        Type *t = (Type*) n->as.binary.right->stype;
        if (t && t->kind == TYPE_ANY) { cg_call(cg, cg->import_unbox_f64); rt = WASM_F64; wt = WASM_F64; }
      }
      cg_convert(cg, rt, wt);
      if (cg_is_cmp(n->as.binary.op)) {
        cg_op(cg, cg_cmp_op(n->as.binary.op, wt));
        return WASM_I32;
      }
      cg_op(cg, cg_arith_op(n->as.binary.op, wt));
      return wt;
    }
    case NODE_LOGICAL: {
      unsigned char lt = cg_expr(cg, n->as.binary.left);
      unsigned char rt;
      cg_coerce_bool(cg, lt);
      rt = cg_expr(cg, n->as.binary.right);
      cg_coerce_bool(cg, rt);
      cg_op(cg, n->as.binary.op == TOK_LAND ? 0x71 : 0x72);
      return WASM_I32;
    }
    case NODE_UNARY: {
      unsigned char wt = cg_expr(cg, n->as.unary.operand);
      if (n->as.unary.op == TOK_SUB) { cg_op(cg, 0x9A); return WASM_F64; }
      if (n->as.unary.op == TOK_NOT) { cg_coerce_bool(cg, wt); cg_op(cg, 0x45); return WASM_I32; }
      return wt;
    }
    case NODE_CALL: {
      Node *callee = n->as.call.callee;
      if (callee->type == NODE_IDENT && n->as.call.args.count == 1) {
        Node *a0 = n->as.call.args.items[0];
        Type *at = (Type*) a0->stype;
        if (string_equal_cstr(callee->as.ident.name, "String")) {
          unsigned char wt = cg_expr(cg, a0);
          (void) wt;
          if (!(at && at->kind == TYPE_ANY)) { cg_box(cg, at); }
          cg_call(cg, cg->import_str_of_box);
          return WASM_I32;
        }
        if (string_equal_cstr(callee->as.ident.name, "Number")) {
          unsigned char wt = cg_expr(cg, a0);
          if (at && at->kind == TYPE_STRING) {
            cg_call(cg, cg_func_index(cg, NULL, GetStr("parseFloat")));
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
            cg_f64(cg, 10);
            cg_call(cg, cg_func_index(cg, NULL, GetStr("parseInt")));
          } else if (at && at->kind == TYPE_ANY) {
            cg_call(cg, cg->import_unbox_f64);
          } else {
            cg_convert(cg, wt, WASM_F64);
          }
          return WASM_F64;
        }
        if (string_equal_cstr(callee->as.ident.name, "Boolean")) {
          unsigned char wt = cg_expr(cg, a0);
          cg_coerce_bool(cg, wt);
          return WASM_I32;
        }
      }
      if (callee->type == NODE_MEMBER) {
        Type *ot = (Type*) callee->as.member.obj->stype;
        if (ot && ot->kind == TYPE_STRING) {
          char buf[128];
          int fi;
          snprintf(buf, sizeof(buf), "str_%.100s", callee->as.member.name.c_str);
          fi = cg_func_index(cg, NULL, string_from_parts(buf, strlen(buf)));
          if (fi >= 0) {
            Node *d = cg_func_decl(cg, fi);
            int np = d ? d->as.function.params.count : 0;
            int i;
            cg_expr(cg, callee->as.member.obj);
            for (i = 0; i < n->as.call.args.count && i + 1 < np; i++) {
              Node *a = n->as.call.args.items[i];
              cg_expr(cg, a);
              if (d) { cg_coerce_to(cg, (Type*) a->stype, (Type*) d->as.function.params.items[i + 1]->stype); }
            }
            for (i = n->as.call.args.count + 1; i < np; i++) {
              Node *pp = d->as.function.params.items[i];
              if (pp->as.param.value) { cg_expr(cg, pp->as.param.value); }
              else if (wasm_type_from_name(pp->as.param.type) == WASM_F64) { cg_f64(cg, 0); }
              else { cg_i32(cg, 0); }
            }
            return cg_call_typed(cg, fi, d ? (Type*) d->stype : NULL);
          }
        }
      }
      if (callee->type == NODE_IDENT &&
          string_equal_cstr(callee->as.ident.name, "__cell_load")) {
        unsigned char wt = wasm_type_of((Type*) n->stype);
        cg_expr(cg, n->as.call.args.items[0]);
        cg_convert(cg, WASM_F64, WASM_I32);
        if (wt == WASM_F64) { cg_load(cg, 0x2B, 0, 3); }
        else { cg_load(cg, 0x28, 0, 2); }
        return wt;
      }
      if (callee->type == NODE_IDENT &&
          string_equal_cstr(callee->as.ident.name, "__cell_store")) {
        unsigned char vt = wasm_type_of((Type*) n->as.call.args.items[1]->stype);
        cg_expr(cg, n->as.call.args.items[0]);
        cg_convert(cg, WASM_F64, WASM_I32);
        cg_expr(cg, n->as.call.args.items[1]);
        if (vt == WASM_F64) { cg_store(cg, 0x39, 0, 3); }
        else { cg_store(cg, 0x36, 0, 2); }
        cg_i32(cg, 0);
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
      if (callee->type == NODE_MEMBER) {
        Node *obj = callee->as.member.obj;
        Type *ot = (Type*) obj->stype;
        Method *m = class_find_method(ot, callee->as.member.name);
        if (m && (m->flags & MOD_STATIC) && cg_is_class_ref(cg, obj)) {
          int fi = cg_func_index(cg, ot, callee->as.member.name);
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
        cg_error(cg, n, "call to unknown method");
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
          if (m && cg->self->info && cg->self->info->vtable_size > 0) {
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
      cg_error(cg, n, "call to unknown function");
      cg_i32(cg, 0);
      return WASM_I32;
    }
    case NODE_MEMBER: {
      Type *ot = (Type*) n->as.member.obj->stype;
      Field *f;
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
      cg_expr(cg, n->as.member.obj);
      f = class_find_field(ot, n->as.member.name);
      if (ot && ot->kind == TYPE_STRING && string_equal_cstr(n->as.member.name, "length")) {
        cg_call(cg, cg->import_strlen);
        cg_op(cg, 0xB7);
        return WASM_F64;
      }
      if (f) {
        cg_field_load(cg, f->type, 12 + f->offset);
        return wasm_type_of(f->type);
      }
      {
        Method *g = class_find_accessor(ot, n->as.member.name, MOD_GET);
        if (g && g->func_index >= 0) {
          return cg_call_typed(cg, g->func_index, g->type);
        }
      }
      {
        Method *gk = class_find_method(ot, GetStr("__getKey"));
        if (gk) {
          int fi = cg_func_index(cg, ot, GetStr("__getKey"));
          cg_i32(cg, cg_string(cg, n->as.member.name));
          return cg_call_typed(cg, fi, gk->type);
        }
      }
      cg_error(cg, n, "unknown member");
      cg_i32(cg, 0);
      return WASM_I32;
    }
    case NODE_INDEX: {
      Type *ot = (Type*) n->as.index.obj->stype;
      int fi = cg_func_index(cg, ot, GetStr("__get"));
      if (fi < 0) { cg_error(cg, n, "indexing requires a get method"); cg_i32(cg, 0); return WASM_I32; }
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
      Method *sm;
      int ctor, setk, i;
      if (!ci) { cg_error(cg, n, "object type"); cg_i32(cg, 0); return WASM_I32; }
      ctor = cg_func_index(cg, ct, ct->name);
      sm = class_find_method(ct, GetStr("__setKey"));
      setk = cg_func_index(cg, ct, GetStr("__setKey"));
      cg_i32(cg, 12 + ci->size);
      cg_call(cg, cg->import_alloc);
      cg_tee(cg, cg->scratch);
      cg_i32(cg, 0); cg_store(cg, 0x36, 0, 2);
      cg_get(cg, cg->scratch); cg_i32(cg, ci->id); cg_store(cg, 0x36, 4, 2);
      cg_get(cg, cg->scratch); cg_i32(cg, ci->vtable_base); cg_store(cg, 0x36, 8, 2);
      if (ctor >= 0) { cg_get(cg, cg->scratch); cg_call(cg, ctor); }
      for (i = 0; i < n->as.object.props.count; i++) {
        Node *pr = n->as.object.props.items[i];
        Node *val = pr->as.property.value;
        cg_get(cg, cg->scratch);
        cg_i32(cg, cg_string(cg, pr->as.property.key));
        cg_expr(cg, val);
        if (sm && sm->decl->as.function.params.count > 1) {
          cg_coerce_to(cg, (Type*) val->stype, (Type*) sm->decl->as.function.params.items[1]->stype);
        }
        if (setk >= 0) { cg_call(cg, setk); }
      }
      cg_get(cg, cg->scratch);
      return WASM_I32;
    }
    case NODE_ARRAY: {
      Type *ct = (Type*) n->stype;
      ClassInfo *ci = ct ? ct->info : NULL;
      Method *pm;
      int ctor, pushm, i;
      if (!ci) { cg_error(cg, n, "array type"); cg_i32(cg, 0); return WASM_I32; }
      ctor = cg_func_index(cg, ct, ct->name);
      pm = class_find_method(ct, GetStr("push"));
      pushm = cg_func_index(cg, ct, GetStr("push"));
      cg_i32(cg, 12 + ci->size);
      cg_call(cg, cg->import_alloc);
      cg_tee(cg, cg->scratch);
      cg_i32(cg, 0); cg_store(cg, 0x36, 0, 2);
      cg_get(cg, cg->scratch); cg_i32(cg, ci->id); cg_store(cg, 0x36, 4, 2);
      cg_get(cg, cg->scratch); cg_i32(cg, ci->vtable_base); cg_store(cg, 0x36, 8, 2);
      if (ctor >= 0) { cg_get(cg, cg->scratch); cg_call(cg, ctor); }
      for (i = 0; i < n->as.array.items.count; i++) {
        Node *it = n->as.array.items.items[i];
        cg_get(cg, cg->scratch);
        cg_expr(cg, it);
        if (pm && pm->decl->as.function.params.count) {
          cg_coerce_to(cg, (Type*) it->stype, (Type*) pm->decl->as.function.params.items[0]->stype);
        }
        if (pushm >= 0) { cg_call(cg, pushm); }
      }
      cg_get(cg, cg->scratch);
      return WASM_I32;
    }
    case NODE_NEW: {
      Node *callee = n->as.new_.callee;
      Type *ct = (Type*) callee->stype;
      ClassInfo *ci = ct ? ct->info : NULL;
      int fi;
      if (!ci) {
        cg_error(cg, n, "new on non-class type");
        cg_i32(cg, 0);
        return WASM_I32;
      }
      cg_i32(cg, 12 + ci->size);
      cg_call(cg, cg->import_alloc);
      cg_tee(cg, cg->scratch);
      cg_i32(cg, 0);
      cg_store(cg, 0x36, 0, 2);
      cg_get(cg, cg->scratch);
      cg_i32(cg, ci->id);
      cg_store(cg, 0x36, 4, 2);
      cg_get(cg, cg->scratch);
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
        cg_error(cg, n, "class has no constructor");
        cg_i32(cg, 0);
        return WASM_I32;
      }
      cg_get(cg, cg->scratch);
      cg_emit_args(cg, &n->as.new_.args, cg_func_decl(cg, fi));
      cg_call(cg, fi);
      cg_get(cg, cg->scratch);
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

static int cg_stmt(Codegen *cg, Node *n) {
  int i;
  if (!n) { return 0; }
  switch (n->type) {
    case NODE_BLOCK:
      for (i = 0; i < n->as.block.stmts.count; i++) { cg_stmt(cg, n->as.block.stmts.items[i]); }
      return 0;
    case NODE_VAR:
      for (i = 0; i < n->as.var.decls.count; i++) {
        Node *d = n->as.var.decls.items[i];
        CGLocal *l = cg_local(cg, d->as.vardecl.name);
        unsigned char vt;
        if (!d->as.vardecl.init) { continue; }
        vt = cg_expr(cg, d->as.vardecl.init);
        (void) vt;
        if (l) {
          Type *dt = (Type*) d->stype;
          Type *it = (Type*) d->as.vardecl.init->stype;
          cg_coerce_to(cg, it, dt);
          if (is_ref_type(dt)) {
            cg_get(cg, l->index);
            cg_release_value(cg, dt);
            cg_retain(cg);
          }
          cg_set(cg, l->index);
        }
      }
      cg_exc_check(cg);
      return 0;
    case NODE_EXPRSTMT:
      cg_expr(cg, n->as.exprstmt.expr);
      cg_op(cg, 0x1A);
      cg_exc_check(cg);
      return 0;
    case NODE_IF: {
      unsigned char ct = cg_expr(cg, n->as.if_.cond);
      cg_coerce_bool(cg, ct);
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
      int bidx, lidx;
      cg_block_begin(cg, 0); bidx = cg->nlabels - 1;
      cg_block_begin(cg, 1); lidx = cg->nlabels - 1;
      cg->brk[cg->nbrk++] = bidx;
      cg->cont[cg->ncont++] = lidx;
      ct = cg_expr(cg, n->as.while_.cond);
      cg_coerce_bool(cg, ct);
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
      int bidx, lidx;
      cg_block_begin(cg, 0); bidx = cg->nlabels - 1;
      cg_block_begin(cg, 1); lidx = cg->nlabels - 1;
      cg->brk[cg->nbrk++] = bidx;
      cg->cont[cg->ncont++] = lidx;
      cg_stmt(cg, n->as.do_.body);
      ct = cg_expr(cg, n->as.do_.cond);
      cg_coerce_bool(cg, ct);
      cg_br_if(cg, lidx);
      cg->nbrk--; cg->ncont--;
      cg_block_end(cg);
      cg_block_end(cg);
      return 0;
    }
    case NODE_FOR: {
      int bidx, lidx, cidx;
      if (n->as.for_.init && n->as.for_.init->type == NODE_VAR) {
        cg_stmt(cg, n->as.for_.init);
      } else if (n->as.for_.init) {
        cg_expr(cg, n->as.for_.init);
        cg_op(cg, 0x1A);
      }
      cg_block_begin(cg, 0); bidx = cg->nlabels - 1;
      cg_block_begin(cg, 1); lidx = cg->nlabels - 1;
      if (n->as.for_.cond) {
        unsigned char ct = cg_expr(cg, n->as.for_.cond);
        cg_coerce_bool(cg, ct);
        cg_op(cg, 0x45);
        cg_br_if(cg, bidx);
      }
      cg_block_begin(cg, 0); cidx = cg->nlabels - 1;
      cg->brk[cg->nbrk++] = bidx;
      cg->cont[cg->ncont++] = cidx;
      cg_stmt(cg, n->as.for_.body);
      cg->nbrk--; cg->ncont--;
      cg_block_end(cg);
      if (n->as.for_.update) {
        cg_expr(cg, n->as.for_.update);
        cg_op(cg, 0x1A);
      }
      cg_br(cg, lidx);
      cg_block_end(cg);
      cg_block_end(cg);
      return 0;
    }
    case NODE_RETURN: {
      int ret_slot = -1;
      if (n->as.ret.value) {
        cg_expr(cg, n->as.ret.value);
        if (cg->cur_ret) { cg_coerce_to(cg, (Type*) n->as.ret.value->stype, cg->cur_ret); }
        ret_slot = wasm_add_local(cg->cur, cg->cur_ret_wtype) + cg->nparams;
        cg_set(cg, ret_slot);
      }
      cg_emit_finally_from(cg, 0);
      if (ret_slot >= 0) { cg_get(cg, ret_slot); }
      cg_op(cg, 0x0F);
      return 0;
    }
    case NODE_FORIN: {
      Node *iter = n->as.forin.iter;
      Type *ct = (Type*) iter->stype;
      CGLocal *lv = NULL;
      int geti, bidx, lidx, cidx;
      int len_tmp = wasm_add_local(cg->cur, WASM_F64) + cg->nparams;
      if (n->as.forin.decl->type == NODE_VAR && n->as.forin.decl->as.var.decls.count) {
        lv = cg_local(cg, n->as.forin.decl->as.var.decls.items[0]->as.vardecl.name);
      }
      if (!n->as.forin.each) { cg_error(cg, n, "for-in not supported yet"); return 0; }
      cg_expr(cg, iter);
      cg_set(cg, cg->vtmp);
      cg_f64(cg, 0.0);
      cg_set(cg, cg->scratch_f);
      geti = cg_func_index(cg, ct, GetStr("__get"));
      cg_block_begin(cg, 0); bidx = cg->nlabels - 1;
      cg_block_begin(cg, 1); lidx = cg->nlabels - 1;
      {
        Field *lf = class_find_field(ct, GetStr("length"));
        if (lf) {
          cg_get(cg, cg->vtmp);
          cg_field_load(cg, lf->type, 12 + lf->offset);
          cg_convert(cg, wasm_type_of(lf->type), WASM_F64);
        } else {
          Method *get = class_find_accessor(ct, GetStr("length"), MOD_GET);
          int fi = get ? cg_func_index(cg, get->owner, get->name) : -1;
          if (fi >= 0) {
            cg_get(cg, cg->vtmp);
            cg_call_typed(cg, fi, get->type);
            cg_convert(cg, wasm_type_of(get->type), WASM_F64);
          } else {
            cg_f64(cg, 0);
          }
        }
        cg_set(cg, len_tmp);
      }
      cg_get(cg, cg->scratch_f);
      cg_get(cg, len_tmp);
      cg_op(cg, 0x66);
      cg_br_if(cg, bidx);
      cg_block_begin(cg, 0); cidx = cg->nlabels - 1;
      cg->brk[cg->nbrk++] = bidx;
      cg->cont[cg->ncont++] = cidx;
      cg_get(cg, cg->vtmp);
      cg_get(cg, cg->scratch_f);
      {
        Method *gm = class_find_method(ct, GetStr("__get"));
        if (geti >= 0) { cg_call_typed(cg, geti, gm ? gm->type : NULL); }
        else { cg_i32(cg, 0); }
        if (lv) {
          Type *vt = (Type*) n->as.forin.decl->as.var.decls.items[0]->stype;
          cg_coerce_to(cg, gm ? gm->type : NULL, vt);
          cg_set(cg, lv->index);
        } else { cg_op(cg, 0x1A); }
      }
      cg_stmt(cg, n->as.forin.body);
      cg->nbrk--; cg->ncont--;
      cg_block_end(cg);
      cg_get(cg, cg->scratch_f);
      cg_f64(cg, 1.0);
      cg_op(cg, 0xA0);
      cg_set(cg, cg->scratch_f);
      cg_br(cg, lidx);
      cg_block_end(cg);
      cg_block_end(cg);
      return 0;
    }
    case NODE_SWITCH: {
      NodeList *cases = &n->as.switch_.cases;
      unsigned char wt = wasm_type_of((Type*) n->as.switch_.disc->stype);
      int disc_tmp = (wt == WASM_F64) ? cg->scratch_f : cg->scratch2;
      CGGroup *groups = NULL;
      int ng = 0, ccap = 0, i;
      Node *pending[128];
      int npending = 0;
      int bidx;
      cg_expr(cg, n->as.switch_.disc);
      cg_set(cg, disc_tmp);
      for (i = 0; i < cases->count; i++) {
        Node *c = cases->items[i];
        if (ng == ccap) { ccap = ccap ? ccap * 2 : 8; groups = realloc(groups, sizeof(CGGroup) * (size_t) ccap); }
        if (!c->as.case_.test) {
          groups[ng].tests = NULL; groups[ng].ntests = 0;
          groups[ng].body = c->as.case_.body; groups[ng].is_default = 1; ng++;
          npending = 0;
        } else {
          pending[npending++] = c->as.case_.test;
          if (c->as.case_.body.count > 0) {
            Node **ts = malloc(sizeof(Node*) * (size_t) npending);
            memcpy(ts, pending, sizeof(Node*) * (size_t) npending);
            groups[ng].tests = ts; groups[ng].ntests = npending;
            groups[ng].body = c->as.case_.body; groups[ng].is_default = 0; ng++;
            npending = 0;
          }
        }
      }
      if (npending > 0) {
        if (ng == ccap) { ccap = ccap ? ccap * 2 : 8; groups = realloc(groups, sizeof(CGGroup) * (size_t) ccap); }
        {
          Node **ts = malloc(sizeof(Node*) * (size_t) npending);
          memcpy(ts, pending, sizeof(Node*) * (size_t) npending);
          groups[ng].tests = ts; groups[ng].ntests = npending;
          groups[ng].body.count = 0; groups[ng].body.items = NULL; groups[ng].body.cap = 0;
          groups[ng].is_default = 0; ng++;
        }
      }
      cg_block_begin(cg, 0); bidx = cg->nlabels - 1;
      cg->brk[cg->nbrk++] = bidx;
      cg_switch_emit(cg, groups, ng, 0, disc_tmp, wt);
      cg->nbrk--;
      cg_block_end(cg);
      for (i = 0; i < ng; i++) { free(groups[i].tests); }
      free(groups);
      return 0;
    }
    case NODE_THROW: {
      Type *vt = (Type*) n->as.throw_.value->stype;
      cg_expr(cg, n->as.throw_.value);
      if (vt && vt->kind != TYPE_ANY) { cg_box(cg, vt); }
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
      if (catches->count > 0) { cg->catch_stack[cg->ncatch++] = hidx; }
      for (i = 0; i < catches->count; i++) {
        Node *c = catches->items[i];
        CGLocal *cv = cg_local(cg, c->as.catch_.name);
        cg_catch_match(cg, (Type*) c->stype);
        cg_if_begin(cg);
        cg_gget(cg, cg->exc_global);
        if (cv) {
          if (cv->type && cv->type->kind != TYPE_ANY) { cg_unbox(cg, cv->type); }
          cg_set(cg, cv->index);
        } else { cg_op(cg, 0x1A); }
        cg_i32(cg, 0);
        cg_gset(cg, cg->exc_global);
        cg_stmt(cg, c->as.catch_.body);
        cg_op(cg, 0x05);
      }
      for (i = 0; i < catches->count; i++) { cg_block_end(cg); }
      if (catches->count > 0) { cg->ncatch--; }
      cg_block_end(cg);
      if (has_finally) { cg->nfinally--; }

      if (has_finally) { cg_stmt(cg, n->as.try_.finally_); }
      cg_exc_check(cg);
      cg_gget(cg, cg->exc_global);
      cg_op(cg, 0x45);
      cg_if_begin(cg);
      cg_get(cg, slot);
      cg_gset(cg, cg->exc_global);
      cg_block_end(cg);
      return 0;
    }
    case NODE_BREAK:
      if (cg->nbrk > 0) { cg_br(cg, cg->brk[cg->nbrk - 1]); }
      else { cg_error(cg, n, "break outside loop"); }
      return 0;
    case NODE_CONTINUE:
      if (cg->ncont > 0) { cg_br(cg, cg->cont[cg->ncont - 1]); }
      else { cg_error(cg, n, "continue outside loop"); }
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

static void cg_emit_finally_from(Codegen *cg, int from) {
  int saved = cg->nfinally;
  int i;
  for (i = saved - 1; i >= from; i--) {
    Node *finally_ = cg->finally_stack[i];
    cg->nfinally = i;
    cg_stmt(cg, finally_);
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
      cg_set(cg, cg->scratch2);
      cg_catch_tag(cg, 3.0);
      cg_if_begin(cg);
      cg_gget(cg, cg->exc_global);
      cg_call(cg, cg->import_unbox_ref);
      cg_set(cg, cg->vtmp2);
      cg_is_check(cg, type);
      cg_set(cg, cg->scratch2);
      cg_block_end(cg);
      cg_get(cg, cg->scratch2);
      return;
    case TYPE_OBJECT: case TYPE_ARRAY: case TYPE_FUNCTION:
      cg_catch_tag(cg, 3.0);
      return;
    default:
      cg_i32(cg, 0);
      return;
  }
}

static unsigned char cg_call_typed(Codegen *cg, int fi, Type *ret_type) {
  Node *decl = cg_func_decl(cg, fi);
  cg_call(cg, fi);
  if (decl && cg_ret_is_void(decl)) {
    cg_i32(cg, 0);
    return WASM_I32;
  }
  {
    unsigned char wt = ret_type ? wasm_type_of(ret_type) : WASM_I32;
    int tmp = wt == WASM_F64 ? cg->scratch_f : cg->scratch2;
    cg_set(cg, tmp);
    cg_exc_check(cg);
    cg_get(cg, tmp);
    return wt;
  }
}

static void cg_emit_args(Codegen *cg, NodeList *args, Node *decl) {
  int i;
  int nparams = decl ? decl->as.function.params.count : 0;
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
    if (p->as.param.value) { cg_expr(cg, p->as.param.value); }
    else if (wasm_type_from_name(p->as.param.type) == WASM_F64) { cg_f64(cg, 0); }
    else { cg_i32(cg, 0); }
  }
}

static unsigned char cg_dyn_call(Codegen *cg, Node *obj, NodeList *args, Method *m) {
  unsigned char params[16];
  int np = 1;
  int i, ti;
  int has_result = 0;
  unsigned char result = 0;
  params[0] = WASM_I32;
  for (i = 0; i < m->decl->as.function.params.count && np < 16; i++) {
    params[np++] = wasm_type_from_name(m->decl->as.function.params.items[i]->as.param.type);
  }
  if (m->decl->as.function.rettype.size &&
      !string_equal_cstr(m->decl->as.function.rettype, "void")) {
    has_result = 1;
    result = wasm_type_from_name(m->decl->as.function.rettype);
  }
  ti = cg_sig(cg, params, np, has_result, result);
  if (obj) { cg_expr(cg, obj); }
  else {
    CGLocal *t = cg_local(cg, GetStr("this"));
    if (t) { cg_get(cg, t->index); } else { cg_i32(cg, 0); }
  }
  cg_tee(cg, cg->vtmp);
  cg_load(cg, 0x28, 8, 2);
  cg_i32(cg, m->slot);
  cg_op(cg, 0x6A);
  cg_set(cg, cg->vtmp2);
  cg_get(cg, cg->vtmp);
  cg_emit_args(cg, args, m->decl);
  cg_get(cg, cg->vtmp2);
  cg_op(cg, 0x11);
  wasm_buf_leb(&cg->cur->code, (uint32_t) ti);
  wasm_buf_leb(&cg->cur->code, 0);
  if (has_result) { return result; }
  cg_i32(cg, 0);
  return WASM_I32;
}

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
  Method *dm = (t && t->info) ? class_find_method(t, GetStr("dispose")) : NULL;
  int fi = dm ? cg_func_index(cg, t, GetStr("dispose")) : -1;
  cg_tee(cg, cg->rel_tmp);
  cg_call(cg, cg->import_release);
  cg_if_begin(cg);
  if (fi >= 0) {
    cg_get(cg, cg->rel_tmp);
    cg_call(cg, fi);
  }
  cg_get(cg, cg->rel_tmp);
  cg_call(cg, cg->import_gc_free);
  cg_block_end(cg);
}

static int cg_declare(Codegen *cg, Node *fn, Type *owner, const char *export_name) {
  unsigned char params[16];
  int nparams = 0;
  int has_result = 0;
  unsigned char result = 0;
  int type_idx;
  int has_this = owner && !(fn->as.function.flags & MOD_STATIC) ? 1 : 0;
  int i;
  if (has_this) { params[nparams++] = WASM_I32; }
  for (i = 0; i < fn->as.function.params.count && nparams < 16; i++) {
    Node *p = fn->as.function.params.items[i];
    params[nparams++] = wasm_type_from_name(p->as.param.type);
  }
  if (fn->as.function.rettype.size &&
      !string_equal_cstr(fn->as.function.rettype, "void")) {
    has_result = 1;
    result = wasm_type_from_name(fn->as.function.rettype);
  }
  type_idx = cg_sig(cg, params, nparams, has_result, result);
  wasm_add_func(&cg->wasm, type_idx, export_name);
  return cg->wasm.nimports + cg->wasm.nfuncs - 1;
}

static void cg_body(Codegen *cg, Node *fn, Type *owner, int wasm_index) {
  unsigned char params[16];
  int nparams = 0;
  int has_result = 0;
  unsigned char result = 0;
  int has_this = owner && !(fn->as.function.flags & MOD_STATIC) ? 1 : 0;
  int i;

  if (has_this) { params[nparams++] = WASM_I32; }
  for (i = 0; i < fn->as.function.params.count && nparams < 16; i++) {
    params[nparams++] = wasm_type_from_name(fn->as.function.params.items[i]->as.param.type);
  }
  if (fn->as.function.rettype.size &&
      !string_equal_cstr(fn->as.function.rettype, "void")) {
    has_result = 1;
    result = wasm_type_from_name(fn->as.function.rettype);
  }
  cg->cur = &cg->wasm.funcs[wasm_index - cg->wasm.nimports];
  cg->nlocals = 0;
  cg->nparams = nparams;
  cg->nlabels = 0;
  cg->nbrk = 0;
  cg->ncont = 0;
  cg->cur_ret = (Type*) fn->stype;
  cg->scratch = wasm_add_local(cg->cur, WASM_I32) + nparams;
  cg->scratch2 = wasm_add_local(cg->cur, WASM_I32) + nparams;
  cg->scratch_f = wasm_add_local(cg->cur, WASM_F64) + nparams;
  cg->vtmp = wasm_add_local(cg->cur, WASM_I32) + nparams;
  cg->vtmp2 = wasm_add_local(cg->cur, WASM_I32) + nparams;
  cg->obj_tmp = wasm_add_local(cg->cur, WASM_I32) + nparams;
  cg->rel_tmp = wasm_add_local(cg->cur, WASM_I32) + nparams;
  cg->ncatch = 0;
  cg->nfinally = 0;
  cg->cur_has_result = has_result;
  cg->cur_is_main = cg->main_index == wasm_index;
  cg->cur_ret_wtype = result;

  if (has_this) {
    if (cg->nlocals == cg->clocals) {
      cg->clocals = cg->clocals ? cg->clocals * 2 : 8;
      cg->locals = realloc(cg->locals, sizeof(CGLocal) * (size_t) cg->clocals);
    }
    cg->locals[cg->nlocals].name = GetStr("this");
    cg->locals[cg->nlocals].index = 0;
    cg->locals[cg->nlocals].wtype = WASM_I32;
    cg->locals[cg->nlocals].is_ref = 0;
    cg->locals[cg->nlocals].type = NULL;
    cg->nlocals++;
  }

  for (i = 0; i < fn->as.function.params.count; i++) {
    Node *p = fn->as.function.params.items[i];
    Type *pt = (Type*) p->stype;
    if (cg->nlocals == cg->clocals) {
      cg->clocals = cg->clocals ? cg->clocals * 2 : 8;
      cg->locals = realloc(cg->locals, sizeof(CGLocal) * (size_t) cg->clocals);
    }
    cg->locals[cg->nlocals].name = p->as.param.name;
    cg->locals[cg->nlocals].index = i + (has_this ? 1 : 0);
    cg->locals[cg->nlocals].wtype = params[i + (has_this ? 1 : 0)];
    cg->locals[cg->nlocals].is_ref = is_ref_type(pt);
    cg->locals[cg->nlocals].type = pt;
    cg->nlocals++;
  }

  cg_collect(cg, fn->as.function.body);
  cg_stmt(cg, fn->as.function.body);
  cg_release_locals(cg, cg->nparams);
  if (has_result) {
    if (result == WASM_F64) { cg_f64(cg, 0); } else { cg_i32(cg, 0); }
    cg_op(cg, 0x0F);
  }
}

/* Emit a release for every ref-typed local with index >= from. */
static void cg_release_locals(Codegen *cg, int from) {
  int i;
  for (i = cg->nlocals - 1; i >= 0; i--) {
    if (!cg->locals[i].is_ref || cg->locals[i].index < from) { continue; }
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
  if (owner && !(fn->as.function.flags & MOD_STATIC)) { params[nparams++] = WASM_I32; }
  for (i = 0; i < fn->as.function.params.count && nparams < 16; i++) {
    params[nparams++] = wasm_type_from_name(fn->as.function.params.items[i]->as.param.type);
  }
  if (fn->as.function.rettype.size &&
      !string_equal_cstr(fn->as.function.rettype, "void")) {
    has_result = 1;
    result = wasm_type_from_name(fn->as.function.rettype);
  }
  ti = cg_sig(cg, params, nparams, has_result, result);
  return wasm_add_import(&cg->wasm, "env",
    cg_export_name(cg, fn->as.function.name), ti);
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
      cg_walk(cg, n->as.package.body);
      break;
    case NODE_BLOCK:
      for (i = 0; i < n->as.block.stmts.count; i++) {
        n->as.block.stmts.items[i]->is_lib = n->is_lib;
        cg_walk(cg, n->as.block.stmts.items[i]);
      }
      break;
    case NODE_IMPORT:
    case NODE_INTERFACE:
      break;
    case NODE_FUNCTION:
      if (n->as.function.name.size) {
        cg_register(cg, NULL, n->as.function.name, n, n->is_lib);
        if (n->as.function.flags & MOD_NATIVE) {
          cg->funcs[cg->nfuncs - 1].index = cg_native(cg, n, NULL);
        }
      }
      break;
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
          }
        }
      }
      if (body && body->type == NODE_BLOCK) {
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
  cg.import_strlen = wasm_add_import(&cg.wasm, "env", "strlen", t_strlen);
  cg.import_alloc = wasm_add_import(&cg.wasm, "env", "gc_alloc", t_alloc);
  cg.import_retain = wasm_add_import(&cg.wasm, "env", "gc_retain", t_ref);
  cg.import_release = wasm_add_import(&cg.wasm, "env", "gc_release", t_refs);
  cg.import_gc_free = wasm_add_import(&cg.wasm, "env", "gc_free", cg_sig(&cg, p_i32, 1, 0, 0));
  cg.import_concat = wasm_add_import(&cg.wasm, "env", "str_concat", t_concat);
  cg.import_numstr = wasm_add_import(&cg.wasm, "env", "str_of_num", t_numstr);
  cg.import_str_of_box = wasm_add_import(&cg.wasm, "env", "str_of_box", cg_sig(&cg, p_i32, 1, 1, WASM_I32));
  {
    int t_boxf = cg_sig(&cg, p_f64, 1, 1, WASM_I32);
    int t_boxr = cg_sig(&cg, p_i32_i32, 2, 1, WASM_I32);
    int t_unboxf = cg_sig(&cg, p_i32, 1, 1, WASM_F64);
    int t_unboxr = cg_sig(&cg, p_i32, 1, 1, WASM_I32);
    cg.import_box_f64 = wasm_add_import(&cg.wasm, "env", "box_f64", t_boxf);
    cg.import_box_ref = wasm_add_import(&cg.wasm, "env", "box_ref", t_boxr);
    cg.import_box_tag = wasm_add_import(&cg.wasm, "env", "box_tag", cg_sig(&cg, p_i32, 1, 1, WASM_F64));
    cg.import_unbox_f64 = wasm_add_import(&cg.wasm, "env", "unbox_f64", t_unboxf);
    cg.import_unbox_ref = wasm_add_import(&cg.wasm, "env", "unbox_ref", t_unboxr);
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
      if (f->is_lib || !f->owner) { continue; }
      if (string_equal_cstr(f->name, "main") &&
          (f->decl->as.function.flags & MOD_STATIC)) { prepass_main = i; break; }
    }
    for (i = 0; prepass_main < 0 && i < cg.nfuncs; i++) {
      CGFunc *f = &cg.funcs[i];
      if (f->is_lib || !f->owner) { continue; }
      if (string_equal(f->name, f->owner->name) &&
          string_equal_cstr(f->owner->name, "Main")) { prepass_main = i; }
    }
    if (prepass_main < 0) {
      for (i = 0; i < cg.nfuncs; i++) {
        CGFunc *f = &cg.funcs[i];
        if (f->is_lib || f->owner) { continue; }
        if (string_equal_cstr(f->name, "main")) { prepass_main = i; break; }
      }
    }
    if (prepass_main < 0) {
      for (i = 0; i < cg.nfuncs; i++) {
        CGFunc *f = &cg.funcs[i];
        if (f->is_lib || !f->owner) { continue; }
        if (string_equal(f->name, f->owner->name)) { prepass_main = i; break; }
      }
    }
    for (i = 0; i < cg.nfuncs; i++) {
      CGFunc *f = &cg.funcs[i];
      const char *exp = NULL;
      if (f->decl->as.function.flags & MOD_NATIVE) { continue; }
      if (i == prepass_main) { exp = "main"; }
      f->index = cg_declare(&cg, f->decl, f->owner, exp);
    }
    cg.main_index = prepass_main >= 0 ? cg.funcs[prepass_main].index : -1;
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
    if (target && target->callback_count) {
      Type *base = NULL;
      unsigned char params[2] = { WASM_I32, WASM_I32 };
      int sig, dispatch;
      size_t k;
      for (i = 0; i < cg.nfuncs; i++) {
        Type *owner = cg.funcs[i].owner;
        if (owner && string_equal_cstr(owner->name, target->base_class)) {
          base = owner;
          break;
        }
      }
      if (!base) {
        cg_error(&cg, NULL, "target callback base class not found");
      } else {
        sig = cg_sig(&cg, params, 2, 0, 0);
        dispatch = wasm_add_func(&cg.wasm, sig, target->dispatcher_export);
        cg.cur = &cg.wasm.funcs[dispatch];
        cg.nlabels = 0;
        for (k = 0; k < target->callback_count; k++) {
          String name = string_from_parts(target->callbacks[k].method,
              strlen(target->callbacks[k].method));
          Method *method = class_find_method(base, name);
          int method_sig;
          if (!method) {
            cg_error(&cg, NULL, "target callback method not found");
            continue;
          }
          if (method->decl->as.function.params.count != 0 || !cg_ret_is_void(method->decl)) {
            cg_error(&cg, method->decl, "target callbacks must have signature void()");
            continue;
          }
          method_sig = cg_sig(&cg, p_i32, 1, 0, 0);
          cg_get(&cg, 1);
          cg_i32(&cg, (int) k);
          cg_op(&cg, 0x46);
          cg_if_begin(&cg);
          cg_get(&cg, 0);
          cg_get(&cg, 0);
          cg_load(&cg, 0x28, 8, 2);
          cg_i32(&cg, method->slot);
          cg_op(&cg, 0x6A);
          cg_op(&cg, 0x11);
          wasm_buf_leb(&cg.cur->code, (uint32_t) method_sig);
          wasm_buf_leb(&cg.cur->code, 0);
          cg_block_end(&cg);
        }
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
        int fi = m ? cg_func_index(&cg, m->owner, m->name) : -1;
        wasm_add_elem(&cg.wasm, fi < 0 ? 0 : fi);
      }
    }
    free(classes);
  }



  if (cg.errors) {
    *out_errors = cg.errors;
    return NULL;
  }
  free(cg.locals);
  free(cg.strings);
  free(cg.funcs);
  buf = wasm_finish(&cg.wasm, out_size);
  *out_errors = 0;
  return buf;
}
