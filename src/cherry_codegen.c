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

#define CG_PAGE_BYTES 0x10000
#define CG_DATA_BASE  0x100

typedef struct CGLocal {
  String name;
  int index;
  unsigned char wtype;
  int is_ref;
} CGLocal;

typedef struct CGString {
  String value;
  int offset;
} CGString;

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
  CGLocal *locals;
  int nlocals;
  int clocals;
  int nparams;
  CGString *strings;
  int nstrings;
  int cstrings;
  int data_next;
  WasmFunc *cur;
  int errors;
} Codegen;

static int cg_stmt(Codegen *cg, Node *n);
static unsigned char cg_expr(Codegen *cg, Node *n);
static void cg_release_locals(Codegen *cg, int from);

static void cg_error(Codegen *cg, Node *n, const char *msg) {
  fprintf(stderr, "%s:%d: error: %s\n", cg->filename, n ? n->line : 0, msg);
  cg->errors++;
}

static int is_ref_type(Type *t) {
  if (!t) { return 0; }
  switch (t->kind) {
    case TYPE_STRING: case TYPE_OBJECT: case TYPE_FUNCTION:
    case TYPE_ARRAY: case TYPE_CLASS:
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

static int cg_add_local(Codegen *cg, String name, unsigned char wtype, int is_ref) {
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
          is_ref_type((Type*) d->stype));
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
      cg_collect(cg, n->as.try_.finally_);
      break;
    default:
      break;
  }
}

static void cg_op(Codegen *cg, unsigned char op) {
  wasm_buf_u8(&cg->cur->code, op);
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

static void cg_call(Codegen *cg, int func_index) {
  wasm_buf_u8(&cg->cur->code, 0x10);
  wasm_buf_leb(&cg->cur->code, (uint32_t) func_index);
}

static void cg_retain(Codegen *cg) {
  cg_call(cg, cg->import_retain);
}

static void cg_release(Codegen *cg) {
  cg_call(cg, cg->import_release);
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

static int cg_is_cmp(TokenType op) {
  switch (op) {
    case TOK_EQ: case TOK_NE: case TOK_SEQ: case TOK_SNE:
    case TOK_LT: case TOK_GT: case TOK_LE: case TOK_GE:
      return 1;
    default:
      return 0;
  }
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
    case NODE_SUPER:
      cg_i32(cg, 0);
      return WASM_I32;
    case NODE_IDENT: {
      CGLocal *l = cg_local(cg, n->as.ident.name);
      if (!l) {
        cg_error(cg, n, "use of unresolved identifier in codegen");
        cg_i32(cg, 0);
        return WASM_I32;
      }
      cg_get(cg, l->index);
      return l->wtype;
    }
    case NODE_ASSIGN: {
      unsigned char wt;
      if (n->as.assign.op != TOK_ASSIGN) {
        cg_error(cg, n, "compound assignment not supported yet");
        cg_i32(cg, 0);
        return WASM_I32;
      }
      if (n->as.assign.target->type != NODE_IDENT) {
        cg_error(cg, n, "assignment target not supported yet");
        cg_i32(cg, 0);
        return WASM_I32;
      }
      wt = cg_expr(cg, n->as.assign.value);
      {
        CGLocal *l = cg_local(cg, n->as.assign.target->as.ident.name);
        if (!l) {
          cg_error(cg, n, "assignment to unresolved identifier");
          return wt;
        }
        cg_convert(cg, wt, l->wtype);
        cg_tee(cg, l->index);
        return l->wtype;
      }
    }
    case NODE_BINARY: {
      unsigned char lt = wasm_type_of((Type*) n->as.binary.left->stype);
      unsigned char rt = wasm_type_of((Type*) n->as.binary.right->stype);
      unsigned char wt = (lt == WASM_F64 || rt == WASM_F64) ? WASM_F64 : WASM_I32;
      cg_expr(cg, n->as.binary.left);
      cg_convert(cg, lt, wt);
      cg_expr(cg, n->as.binary.right);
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
      if (n->as.call.callee->type == NODE_IDENT &&
          string_equal_cstr(n->as.call.callee->as.ident.name, "trace")) {
        unsigned char wt = WASM_I32;
        if (n->as.call.args.count) { wt = cg_expr(cg, n->as.call.args.items[0]); }
        cg_call(cg, wt == WASM_F64 ? cg->import_trace_num : cg->import_trace);
        cg_i32(cg, 0);
        return WASM_I32;
      }
      cg_error(cg, n, "call to unknown function");
      cg_i32(cg, 0);
      return WASM_I32;
    }
    case NODE_MEMBER: {
      unsigned char wt = cg_expr(cg, n->as.member.obj);
      if (wt == WASM_I32 && string_equal_cstr(n->as.member.name, "length")) {
        cg_call(cg, cg->import_strlen);
        cg_op(cg, 0xB7);
        return WASM_F64;
      }
      cg_error(cg, n, "member access not supported yet");
      cg_i32(cg, 0);
      return WASM_I32;
    }
    default:
      cg_error(cg, n, "expression not supported yet");
      cg_i32(cg, 0);
      return WASM_I32;
  }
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
        if (l) {
          cg_convert(cg, vt, l->wtype);
          if (is_ref_type((Type*) n->as.var.decls.items[i]->stype)) {
            cg_retain(cg);
          }
          cg_set(cg, l->index);
        }
      }
      return 0;
    case NODE_EXPRSTMT:
      cg_expr(cg, n->as.exprstmt.expr);
      cg_op(cg, 0x1A);
      return 0;
    case NODE_IF: {
      unsigned char ct = cg_expr(cg, n->as.if_.cond);
      cg_coerce_bool(cg, ct);
      cg_op(cg, 0x04);
      cg_op(cg, 0x40);
      cg_stmt(cg, n->as.if_.then_);
      if (n->as.if_.else_) {
        cg_op(cg, 0x05);
        cg_stmt(cg, n->as.if_.else_);
      }
      cg_op(cg, 0x0B);
      return 0;
    }
    case NODE_WHILE: {
      unsigned char ct;
      cg_op(cg, 0x02); cg_op(cg, 0x40);
      cg_op(cg, 0x03); cg_op(cg, 0x40);
      ct = cg_expr(cg, n->as.while_.cond);
      cg_coerce_bool(cg, ct);
      cg_op(cg, 0x45);
      cg_op(cg, 0x0D); cg_op(cg, 0x01);
      cg_stmt(cg, n->as.while_.body);
      cg_op(cg, 0x0C); cg_op(cg, 0x00);
      cg_op(cg, 0x0B);
      cg_op(cg, 0x0B);
      return 0;
    }
    case NODE_DO: {
      unsigned char ct;
      cg_op(cg, 0x02); cg_op(cg, 0x40);
      cg_op(cg, 0x03); cg_op(cg, 0x40);
      cg_stmt(cg, n->as.do_.body);
      ct = cg_expr(cg, n->as.do_.cond);
      cg_coerce_bool(cg, ct);
      cg_op(cg, 0x0D); cg_op(cg, 0x00);
      cg_op(cg, 0x0B);
      cg_op(cg, 0x0B);
      return 0;
    }
    case NODE_FOR:
      if (n->as.for_.init && n->as.for_.init->type == NODE_VAR) {
        cg_stmt(cg, n->as.for_.init);
      } else if (n->as.for_.init) {
        cg_expr(cg, n->as.for_.init);
        cg_op(cg, 0x1A);
      }
      cg_op(cg, 0x02); cg_op(cg, 0x40);
      cg_op(cg, 0x03); cg_op(cg, 0x40);
      if (n->as.for_.cond) {
        unsigned char ct = cg_expr(cg, n->as.for_.cond);
        cg_coerce_bool(cg, ct);
        cg_op(cg, 0x45);
        cg_op(cg, 0x0D); cg_op(cg, 0x01);
      }
      cg_stmt(cg, n->as.for_.body);
      if (n->as.for_.update) {
        cg_expr(cg, n->as.for_.update);
        cg_op(cg, 0x1A);
      }
      cg_op(cg, 0x0C); cg_op(cg, 0x00);
      cg_op(cg, 0x0B);
      cg_op(cg, 0x0B);
      return 0;
    case NODE_RETURN:
      if (n->as.ret.value) { cg_expr(cg, n->as.ret.value); }
      cg_op(cg, 0x0F);
      return 0;
    case NODE_BREAK:
    case NODE_CONTINUE:
      cg_error(cg, n, "break/continue not supported yet");
      return 0;
    default:
      cg_error(cg, n, "statement not supported yet");
      return 0;
  }
}

static void cg_compile(Codegen *cg, Node *fn, const char *export_name) {
  unsigned char params[16];
  int nparams = 0;
  int has_result = 0;
  unsigned char result = 0;
  int type_idx;
  int i;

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
  cg->cur = &cg->wasm.funcs[cg->wasm.nfuncs - 1];
  cg->nlocals = 0;
  cg->nparams = nparams;

  for (i = 0; i < nparams; i++) {
    Type *pt = (Type*) fn->as.function.params.items[i]->stype;
    if (cg->nlocals == cg->clocals) {
      cg->clocals = cg->clocals ? cg->clocals * 2 : 8;
      cg->locals = realloc(cg->locals, sizeof(CGLocal) * (size_t) cg->clocals);
    }
    cg->locals[cg->nlocals].name = fn->as.function.params.items[i]->as.param.name;
    cg->locals[cg->nlocals].index = i;
    cg->locals[cg->nlocals].wtype = params[i];
    cg->locals[cg->nlocals].is_ref = is_ref_type(pt);
    cg->nlocals++;
  }

  cg_collect(cg, fn->as.function.body);
  cg_stmt(cg, fn->as.function.body);
  cg_release_locals(cg, 0);
  if (has_result) { cg_op(cg, 0x0F); }
}

/* Emit a release for every ref-typed local with index >= from. */
static void cg_release_locals(Codegen *cg, int from) {
  int i;
  for (i = cg->nlocals - 1; i >= 0; i--) {
    if (!cg->locals[i].is_ref || cg->locals[i].index < from) { continue; }
    cg_get(cg, cg->locals[i].index);
    cg_release(cg);
  }
}

static const char* cg_export_name(Codegen *cg, String name) {
  char *p = arena_alloc(cg->arena, name.size + 1, 1);
  memcpy(p, name.c_str, name.size);
  p[name.size] = '\0';
  return p;
}

static void cg_walk(Codegen *cg, Node *n) {
  int i;
  if (!n) { return; }
  switch (n->type) {
    case NODE_PROGRAM:
      for (i = 0; i < n->as.program.body.count; i++) { cg_walk(cg, n->as.program.body.items[i]); }
      break;
    case NODE_PACKAGE:
      cg_walk(cg, n->as.package.body);
      break;
    case NODE_BLOCK:
      for (i = 0; i < n->as.block.stmts.count; i++) { cg_walk(cg, n->as.block.stmts.items[i]); }
      break;
    case NODE_IMPORT:
      break;
    case NODE_FUNCTION:
      cg_compile(cg, n, n->as.function.name.size ? cg_export_name(cg, n->as.function.name) : NULL);
      break;
    case NODE_CLASS: {
      Node *body = n->as.class_.body;
      int found = 0;
      if (body && body->type == NODE_BLOCK) {
        for (i = 0; i < body->as.block.stmts.count; i++) {
          Node *m = body->as.block.stmts.items[i];
          if (m->type == NODE_FUNCTION &&
              string_equal(m->as.function.name, n->as.class_.name)) {
            cg_compile(cg, m, "main");
            found = 1;
          }
        }
      }
      if (!found) { cg_error(cg, n, "class has no constructor for main"); }
      break;
    }
    default:
      cg_error(cg, n, "top-level construct not supported yet");
      break;
  }
}

unsigned char* codegen_build(Arena *arena, Node *root, const char *filename,
    size_t *out_size, int *out_errors) {
  Codegen cg;
  unsigned char p_i32[1] = { WASM_I32 };
  unsigned char p_f64[1] = { WASM_F64 };
  int t_trace, t_trace_num, t_strlen;
  int t_alloc, t_ref, t_refs;
  unsigned char *buf;

  memset(&cg, 0, sizeof(cg));
  cg.arena = arena;
  cg.filename = filename;
  wasm_init(&cg.wasm);
  cg.wasm.memory_min = 1;
  cg.data_next = CG_DATA_BASE;

  t_trace = cg_sig(&cg, p_i32, 1, 0, 0);
  t_trace_num = cg_sig(&cg, p_f64, 1, 0, 0);
  t_strlen = cg_sig(&cg, p_i32, 1, 1, WASM_I32);
  t_alloc = cg_sig(&cg, p_i32, 1, 1, WASM_I32);
  t_ref = cg_sig(&cg, p_i32, 1, 1, WASM_I32);
  t_refs = cg_sig(&cg, p_i32, 1, 0, 0);
  cg.import_trace = wasm_add_import(&cg.wasm, "env", "trace", t_trace);
  cg.import_trace_num = wasm_add_import(&cg.wasm, "env", "trace_num", t_trace_num);
  cg.import_strlen = wasm_add_import(&cg.wasm, "env", "strlen", t_strlen);
  cg.import_alloc = wasm_add_import(&cg.wasm, "env", "gc_alloc", t_alloc);
  cg.import_retain = wasm_add_import(&cg.wasm, "env", "gc_retain", t_ref);
  cg.import_release = wasm_add_import(&cg.wasm, "env", "gc_release", t_refs);

  cg_walk(&cg, root);
  if (cg.errors) {
    *out_errors = cg.errors;
    return NULL;
  }
  free(cg.locals);
  free(cg.strings);
  buf = wasm_finish(&cg.wasm, out_size);
  *out_errors = 0;
  return buf;
}
