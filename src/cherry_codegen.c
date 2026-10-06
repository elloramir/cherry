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
#define CG_CELL_CLASS_ID 0x3FFFFFF1
#define CG_CELL_VALUE 12
#define CG_DATA_BASE  0x200
/* Pointers to locals are held while an expression is generated, and writing a body at a call adds locals: the array must not move then. */
#define CG_LOCALS_MIN 4096

typedef struct CGLocal {
  String name;
  int index;
  unsigned char wtype;
  int is_ref;
  int is_cell;
  int owns_cell;
  int nn;
  int narrow;
  int is_uint;
  Node *known_fn;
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

typedef struct CGCap {
  String name;
  unsigned char wtype;
  int is_ref;
  Type *type;
} CGCap;

/* A function value: either the body of a function expression (fn) or a
** thunk that adapts a declared function/method (target) to the closure ABI. */
typedef struct CGClosure {
  Node *fn;
  int wasm_index;
  Type *self;
  int has_this;
  CGCap *caps;
  int ncaps;
  Node *target;
  Type *target_owner;
  int target_fi;
  int cached;
  int cache_global;
} CGClosure;

typedef struct CGStatic {
  Type *owner;
  Field *field;
  Node *stmt;
} CGStatic;

/* A package-level variable or constant. */
typedef struct CGGlobalVar {
  String name;
  Field *field;
} CGGlobalVar;

typedef struct CGPatch {
  int func;
  int offset;
  int id;
} CGPatch;

/* The locals that the generated code uses as scratch space. They are given to a function when it first uses one, and a body
** written at a call has a set of its own, so that it cannot spoil a value that the code around the call keeps in one. */
enum { LI_NONE, LI_GET, LI_SET, LI_TEE, LI_CONST, LI_CMP, LI_CVT };

typedef struct CGScr {
  int scratch, scratch2, scratch_f, vtmp, vtmp2, fmod_a, fmod_b, obj_tmp, rel_tmp;
  int hk_t, hk_a, hk_r, hk_res, hk_n, hk_b, cc_a, cc_b, cc_r;
  int cell_tmp_i, cell_tmp_f, clo_tmp, env_tmp;
} CGScr;

/* A function whose body is being written where it is called. */
typedef struct CGInline {
  struct CGInline *up;
  Node *decl;
  int result;
  int label;
  int first_local;
  int local_base;
  int tmp_base;
  Type *ret;
  int is_void;
} CGInline;

typedef struct Codegen {
  Arena *arena;
  String pkg;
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
  int import_truthy;
  int import_value_equal;
  int import_str_eq;
  int import_strcmp;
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
  CGScr scr;
  CGScr inl_scr[5];
  int release_from;
  Node *skip_note;
  int pool[32];
  Type *pool_type[32];
  int npool;
  int ntmp;
  int exc_global;
  int catch_stack[64];
  int ncatch;
  Node *finally_stack[64];
  int nfinally;
  int cur_has_result;
  int cur_is_main;
  int cur_is_closure;
  unsigned char cur_ret_wtype;
  int labels[256];
  int nlabels;
  int brk[64];
  String brk_name[64];
  int nbrk;
  int cont[64];
  String cont_name[64];
  int ncont;
  String pending_label;
  int data_next;
  WasmFunc *cur;
  int cur_fidx;
  int errors;
  CGClosure *closures;
  int nclosures;
  int cclosures;
  int ndone_closures;
  CGPatch *patches;
  int npatches;
  int cpatches;
  int uniform_sig;
  CGStatic *statics;
  int nstatics;
  int cstatics;
  CGGlobalVar *gvars;
  int ngvars;
  int cgvars;
  int init_statics;
  int classname_fn;
  int dynamic_fn;
  int destroy_fn;
  int reflect_get_fn;
  int reflect_set_fn;
  int reflect_names_fn;
  int reflect_all_fn;
  int reflect_flags_fn;
  int check_pos;
  Node *fn_body;
  int skipped;
  int cvt_pk, cvt_pp, cvt_pi;
  int chk[8];
  int nchk;
  int chk_hold;
  Node *safe_upd;
  int no_wrap;
  Node *top_stmt;
  int inline_used;
  Node *discard;
  int li_pos, li_end, li_kind, li_idx;
  struct { int func; int offset; } *hb;
  int nhb, chb;
  int inline_sites;
  int no_devirt;
  CGInline *inl;
  int inline_depth;
} Codegen;

#define SCR(cg, NAME, WT) ((cg)->scr.NAME >= 0 ? (cg)->scr.NAME : ((cg)->scr.NAME = wasm_add_local((cg)->cur, WT) + (cg)->nparams))


static int cg_stmt(Codegen *cg, Node *n);
static unsigned char cg_expr(Codegen *cg, Node *n);
static int types_numeric_kind(Type *t) { return t->kind == TYPE_INT || t->kind == TYPE_UINT || t->kind == TYPE_NUMBER; }
static void cg_release_locals(Codegen *cg, int from);
static int cg_has_release(Codegen *cg, int from);
static int cg_is_cell_load(Node *n);
static int cg_func_index(Codegen *cg, Type *owner, String name);
static void cg_register(Codegen *cg, Type *owner, String name, Node *decl, int is_lib);
static void cg_call(Codegen *cg, int func_index);
static void cg_i32(Codegen *cg, int value);
static void cg_f64(Codegen *cg, double value);
static void cg_load(Codegen *cg, unsigned char op, int offset, int align);
static void cg_store(Codegen *cg, unsigned char op, int offset, int align);
static unsigned char cg_coerce_to(Codegen *cg, Type *from, Type *to);
static unsigned char cg_box(Codegen *cg, Type *from);
static unsigned char cg_unbox(Codegen *cg, Type *to);
static Node* cg_func_decl(Codegen *cg, int index);
static unsigned char cg_call_typed(Codegen *cg, int fi, Type *ret_type);
static unsigned char cg_dyn_call(Codegen *cg, Node *obj, NodeList *args, Method *m);
static Field* cg_find_gvar(Codegen *cg, String name);
static int cg_try_inline_stack(Codegen *cg, int fi);
static int cg_expr_pure(Node *e);
static int cg_expr_pure_in(Codegen *cg, Node *e);
static int cg_required_params(NodeList *ps);
static int cg_defaults_differ(Codegen *cg, String name, int argc);
static void cg_emit_args(Codegen *cg, NodeList *args, Node *decl);
static void cg_release_value(Codegen *cg, Type *t);
static void cg_switch_emit(Codegen *cg, CGGroup *g, int n, int i, int disc, unsigned char wt);

static void cg_error(Codegen *cg, Node *n, const char *msg) {
  fprintf(stderr, "%s:%d: error: %s\n", cg->filename, n ? n->line : 0, msg);
  cg->errors++;
}

/* Error that names the identifier involved. */
static void cg_error_name(Codegen *cg, Node *n, const char *what, String name) {
  fprintf(stderr, "%s:%d: error: %s '%.*s'\n", cg->filename, n ? n->line : 0, what, (int) name.size, name.c_str);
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

static int cg_add_local(Codegen *cg, String name, unsigned char wtype, int is_ref, Type *type) {
  int index;
  if (cg->nlocals == cg->clocals) {
    cg->clocals = cg->clocals ? cg->clocals * 2 : CG_LOCALS_MIN;
    cg->locals = realloc(cg->locals, sizeof(CGLocal) * (size_t) cg->clocals);
  }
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
  if (cg->nlocals == cg->clocals) {
    cg->clocals = cg->clocals ? cg->clocals * 2 : CG_LOCALS_MIN;
    cg->locals = realloc(cg->locals, sizeof(CGLocal) * (size_t) cg->clocals);
  }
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

static void cg_push_brk(Codegen *cg, int idx) {
  cg->brk_name[cg->nbrk] = cg->pending_label;
  cg->brk[cg->nbrk++] = idx;
}

static void cg_push_cont(Codegen *cg, int idx) {
  cg->cont_name[cg->ncont] = cg->pending_label;
  cg->cont[cg->ncont++] = idx;
  cg->pending_label.size = 0;
  cg->pending_label.c_str = NULL;
}

static int cg_find_jump(int *targets, String *names, int n, String label) {
  int i;
  if (label.size == 0) { return n > 0 ? targets[n - 1] : -1; }
  for (i = n - 1; i >= 0; i--) {
    if (string_equal(names[i], label)) { return targets[i]; }
  }
  return -1;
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
    cg->labels[cg->nlabels++] = 0;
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

/* Number % Number as a - b * trunc(a / b); stack: a b -> result. */
static void cg_fmod(Codegen *cg) {
  cg_set(cg, SCR(cg, fmod_b, WASM_F64));
  cg_set(cg, SCR(cg, fmod_a, WASM_F64));
  cg_get(cg, SCR(cg, fmod_a, WASM_F64));
  cg_get(cg, SCR(cg, fmod_a, WASM_F64));
  cg_get(cg, SCR(cg, fmod_b, WASM_F64));
  cg_op(cg, 0xA3);
  cg_op(cg, 0x9D);
  cg_get(cg, SCR(cg, fmod_b, WASM_F64));
  cg_op(cg, 0xA2);
  cg_op(cg, 0xA1);
}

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
  "mem_load_f64", "mem_store_f64", "mem_load_i32", "mem_store_i32", "mem_load_ptr", "mem_store_ptr",
  "mem_load_u8", "mem_store_u8", "mem_copy", "__str_addr", "__addr_str",
  "mem_fill", "mem_pages", "mem_grow", "__any_addr", "__addr_any", "__destroy", "__obj_addr", "__addr_obj", "mem_load_f32", "mem_store_f32"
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

/* Calls into the memory manager and value helpers, which are written in the lib (Heap.as). Their
   parameters are ints and Numbers (f64) while the generated code passes i32 references: the call
   site converts. */
#define CG_HOOK_BASE 0x20000000
typedef struct { const char *native; const char *fn; const char *args; char ret; int guard; } HookDef;
enum {
  HOOK_ALLOC, HOOK_RETAIN, HOOK_RELEASE, HOOK_FREE, HOOK_BOX_F64, HOOK_BOX_REF, HOOK_UNBOX_F64,
  HOOK_UNBOX_REF, HOOK_BOX_TAG, HOOK_TRUTHY, HOOK_VALUE_EQUAL, HOOK_VALUE_HASH, HOOK_STR_OF_BOX,
  HOOK_NUMSTR, HOOK_HEAP_FREE, HOOK_ANY_TO_NUMBER, HOOK_LOOSE_EQ, HOOK_STRICT_EQ, HOOK_COUNT
};
static const HookDef hook_defs[HOOK_COUNT] = {
  { NULL, "gcAlloc", "i", 'i', 0 },
  { "gc_retain_ref", "gcRetain", "i", 'i' },
  { "__release", "gcRelease", "i", 'b' },
  { "ref_free", "gcFree", "i", 'v' },
  { NULL, "boxF64", "F", 'i' },
  { NULL, "boxRef", "ii", 'i' },
  { NULL, "unboxF64", "i", 'F', 1 },
  { NULL, "unboxRef", "i", 'i', 1 },
  { "box_tag", "boxTag", "i", 'F', 1 },
  { NULL, "valueTruthy", "i", 'b' },
  { "value_equal", "valueEqual", "ii", 'b' },
  { "value_hash", "valueHash", "i", 'F' },
  { NULL, "strOfBox", "i", 'b', 1 },
  { NULL, "numStr", "F", 'b' },
  { NULL, "heapFree", "i", 'v' },
  { NULL, "anyToNumber", "i", 'F' },
  { NULL, "looseEquals", "ii", 'b' },
  { NULL, "strictEquals", "ii", 'b' }
};

static int cg_hook_id(String name) {
  int i;
  for (i = 0; i < HOOK_COUNT; i++) {
    if (hook_defs[i].native && string_equal_cstr(name, hook_defs[i].native)) { return i; }
  }
  return -1;
}

/* gcRetain / gcRelease (Heap.as) written out in place: they run on every reference assignment. A managed
   block has bit 31 of the word before its payload set; the rest is the count. Anything below the heap
   base (word at address 4) is a literal and is never counted. */
/* i32.const of the address where the managed heap starts: known when the program is laid out, written in then. */
static void cg_heap_base(Codegen *cg) {
  static const unsigned char pad[5] = { 0x80, 0x80, 0x80, 0x80, 0x00 };
  if (cg->nhb == cg->chb) {
    cg->chb = cg->chb ? cg->chb * 2 : 256;
    cg->hb = realloc(cg->hb, sizeof(*cg->hb) * (size_t) cg->chb);
  }
  cg_op(cg, 0x41);
  cg->hb[cg->nhb].func = cg->cur_fidx;
  cg->hb[cg->nhb].offset = (int) cg->cur->code.len;
  cg->nhb++;
  wasm_buf_bytes(&cg->cur->code, pad, 5);
}

static void cg_inline_retain(Codegen *cg) {
  cg_tee(cg, SCR(cg, hk_t, WASM_I32));
  cg_heap_base(cg);
  cg_op(cg, 0x4F);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_t, WASM_I32)); cg_i32(cg, -4); cg_op(cg, 0x6A); cg_set(cg, SCR(cg, hk_a, WASM_I32));
  cg_get(cg, SCR(cg, hk_a, WASM_I32)); cg_load(cg, 0x28, 0, 2); cg_set(cg, SCR(cg, hk_r, WASM_I32));
  cg_get(cg, SCR(cg, hk_r, WASM_I32)); cg_i32(cg, 0); cg_op(cg, 0x48);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_a, WASM_I32)); cg_get(cg, SCR(cg, hk_r, WASM_I32)); cg_i32(cg, 1); cg_op(cg, 0x6A); cg_store(cg, 0x36, 0, 2);
  cg_block_end(cg);
  cg_block_end(cg);
  cg_get(cg, SCR(cg, hk_t, WASM_I32));
}

static void cg_inline_release(Codegen *cg) {
  cg_set(cg, SCR(cg, hk_t, WASM_I32));
  cg_i32(cg, 0); cg_set(cg, SCR(cg, hk_res, WASM_I32));
  cg_get(cg, SCR(cg, hk_t, WASM_I32)); cg_heap_base(cg);
  cg_op(cg, 0x4F);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_t, WASM_I32)); cg_i32(cg, -4); cg_op(cg, 0x6A); cg_set(cg, SCR(cg, hk_a, WASM_I32));
  cg_get(cg, SCR(cg, hk_a, WASM_I32)); cg_load(cg, 0x28, 0, 2); cg_set(cg, SCR(cg, hk_r, WASM_I32));
  cg_get(cg, SCR(cg, hk_r, WASM_I32)); cg_i32(cg, 0); cg_op(cg, 0x48);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_r, WASM_I32)); cg_i32(cg, 0x1FFFFFFF); cg_op(cg, 0x71); cg_i32(cg, 1); cg_op(cg, 0x4D);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_a, WASM_I32)); cg_get(cg, SCR(cg, hk_r, WASM_I32)); cg_i32(cg, 0x60000000); cg_op(cg, 0x71); cg_store(cg, 0x36, 0, 2);
  cg_i32(cg, 1); cg_set(cg, SCR(cg, hk_res, WASM_I32));
  cg_op(cg, 0x05);
  cg_get(cg, SCR(cg, hk_a, WASM_I32)); cg_get(cg, SCR(cg, hk_r, WASM_I32)); cg_i32(cg, 1); cg_op(cg, 0x6B); cg_store(cg, 0x36, 0, 2);
  cg_block_end(cg);
  cg_block_end(cg);
  cg_block_end(cg);
  cg_get(cg, SCR(cg, hk_res, WASM_I32));
}

/* Drops the construction reference of a new object without freeing it: the count goes back to zero. */
static void cg_inline_unretain(Codegen *cg) {
  cg_tee(cg, SCR(cg, hk_t, WASM_I32));
  cg_heap_base(cg);
  cg_op(cg, 0x4F);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_t, WASM_I32)); cg_i32(cg, -4); cg_op(cg, 0x6A); cg_set(cg, SCR(cg, hk_a, WASM_I32));
  cg_get(cg, SCR(cg, hk_a, WASM_I32)); cg_load(cg, 0x28, 0, 2); cg_set(cg, SCR(cg, hk_r, WASM_I32));
  cg_get(cg, SCR(cg, hk_r, WASM_I32)); cg_i32(cg, 0); cg_op(cg, 0x48);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_r, WASM_I32)); cg_i32(cg, 0x1FFFFFFF); cg_op(cg, 0x71); cg_op(cg, 0x45); cg_op(cg, 0x45);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_a, WASM_I32)); cg_get(cg, SCR(cg, hk_r, WASM_I32)); cg_i32(cg, 1); cg_op(cg, 0x6B); cg_store(cg, 0x36, 0, 2);
  cg_block_end(cg);
  cg_block_end(cg);
  cg_block_end(cg);
  cg_get(cg, SCR(cg, hk_t, WASM_I32));
}

/* gcAlloc with the small-block free list handled in place; anything else calls the lib. */
static void cg_hook_plain(Codegen *cg, int id);
/* An allocation of a size known when compiling (an object, a box, a closure): the free list of that size class is taken at once. */
static void cg_inline_alloc_dyn(Codegen *cg);

static void cg_inline_alloc(Codegen *cg) {
  int size, need, slot, off;
  if (!(cg_last_ins(cg, LI_CONST) && cg->cur->code.p[cg->li_pos] == 0x41)) { cg_inline_alloc_dyn(cg); return; }
  size = cg->li_idx;
  need = (size + 15) & -8;
  if (size < 0 || need > 256) { cg_inline_alloc_dyn(cg); return; }
  cg->cur->code.len = (size_t) cg->li_pos;
  cg->li_kind = LI_NONE;
  slot = 16 + (need >> 3) * 4;
  cg_i32(cg, slot); cg_load(cg, 0x28, 0, 2); cg_set(cg, SCR(cg, hk_b, WASM_I32));
  cg_get(cg, SCR(cg, hk_b, WASM_I32));
  cg_if_begin(cg);
  cg->cur->code.p[cg->cur->code.len - 1] = WASM_I32;
  cg_i32(cg, slot); cg_get(cg, SCR(cg, hk_b, WASM_I32)); cg_load(cg, 0x28, 4, 2); cg_store(cg, 0x36, 0, 2);
  cg_get(cg, SCR(cg, hk_b, WASM_I32)); cg_i32(cg, (int) 0x80000000u); cg_store(cg, 0x36, 4, 2);
  cg_get(cg, SCR(cg, hk_b, WASM_I32)); cg_i32(cg, 8); cg_op(cg, 0x6A); cg_set(cg, SCR(cg, hk_res, WASM_I32));
  if (size <= 96) {
    for (off = 0; off < size; off += 8) {
      cg_get(cg, SCR(cg, hk_res, WASM_I32));
      cg_op(cg, 0x42); cg_op(cg, 0x00);
      cg_store(cg, 0x37, off, 3);
    }
  } else {
    cg_get(cg, SCR(cg, hk_res, WASM_I32)); cg_i32(cg, 0); cg_i32(cg, size);
    cg_op(cg, 0xFC); cg_op(cg, 0x0B); cg_op(cg, 0x00);
  }
  cg_get(cg, SCR(cg, hk_res, WASM_I32));
  cg_op(cg, 0x05);
  cg_i32(cg, size);
  cg_hook_plain(cg, HOOK_ALLOC);
  cg_block_end(cg);
}

static void cg_inline_alloc_dyn(Codegen *cg) {
  cg_set(cg, SCR(cg, hk_t, WASM_I32));
  cg_i32(cg, 0); cg_set(cg, SCR(cg, hk_res, WASM_I32));
  cg_get(cg, SCR(cg, hk_t, WASM_I32)); cg_i32(cg, 15); cg_op(cg, 0x6A); cg_i32(cg, -8); cg_op(cg, 0x71); cg_set(cg, SCR(cg, hk_n, WASM_I32));
  cg_get(cg, SCR(cg, hk_n, WASM_I32)); cg_i32(cg, 256); cg_op(cg, 0x4D);
  cg_if_begin(cg);
  cg_i32(cg, 16);
  cg_get(cg, SCR(cg, hk_n, WASM_I32)); cg_i32(cg, 3); cg_op(cg, 0x76); cg_i32(cg, 2); cg_op(cg, 0x74);
  cg_op(cg, 0x6A); cg_set(cg, SCR(cg, hk_a, WASM_I32));
  cg_get(cg, SCR(cg, hk_a, WASM_I32)); cg_load(cg, 0x28, 0, 2); cg_set(cg, SCR(cg, hk_b, WASM_I32));
  cg_get(cg, SCR(cg, hk_b, WASM_I32));
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_a, WASM_I32)); cg_get(cg, SCR(cg, hk_b, WASM_I32)); cg_load(cg, 0x28, 4, 2); cg_store(cg, 0x36, 0, 2);
  cg_get(cg, SCR(cg, hk_b, WASM_I32)); cg_i32(cg, (int) 0x80000000u); cg_store(cg, 0x36, 4, 2);
  cg_get(cg, SCR(cg, hk_b, WASM_I32)); cg_i32(cg, 8); cg_op(cg, 0x6A); cg_set(cg, SCR(cg, hk_res, WASM_I32));
  cg_get(cg, SCR(cg, hk_res, WASM_I32)); cg_i32(cg, 0); cg_get(cg, SCR(cg, hk_t, WASM_I32));
  cg_op(cg, 0xFC); cg_op(cg, 0x0B); cg_op(cg, 0x00);
  cg_block_end(cg);
  cg_block_end(cg);
  cg_get(cg, SCR(cg, hk_res, WASM_I32)); cg_op(cg, 0x45);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_t, WASM_I32));
  cg_hook_plain(cg, HOOK_ALLOC);
  cg_set(cg, SCR(cg, hk_res, WASM_I32));
  cg_block_end(cg);
  cg_get(cg, SCR(cg, hk_res, WASM_I32));
}

/* gcFree with plain objects handled in place; strings and boxes holding a reference take the lib. */
static void cg_inline_free(Codegen *cg) {
  cg_set(cg, SCR(cg, hk_t, WASM_I32));
  cg_get(cg, SCR(cg, hk_t, WASM_I32)); cg_heap_base(cg); cg_op(cg, 0x4F);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_t, WASM_I32)); cg_i32(cg, -4); cg_op(cg, 0x6A); cg_load(cg, 0x28, 0, 2);
  cg_i32(cg, 0x40000000); cg_op(cg, 0x46);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_t, WASM_I32));
  cg_hook_plain(cg, HOOK_FREE);
  cg_op(cg, 0x05);
  cg_get(cg, SCR(cg, hk_t, WASM_I32)); cg_load(cg, 0x28, 0, 2); cg_i32(cg, 0x424F5831); cg_op(cg, 0x46);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_t, WASM_I32)); cg_load(cg, 0x28, 4, 2); cg_i32(cg, 2); cg_op(cg, 0x6B); cg_i32(cg, 1); cg_op(cg, 0x4D);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_t, WASM_I32));
  cg_hook_plain(cg, HOOK_FREE);
  cg_op(cg, 0x05);
  cg_get(cg, SCR(cg, hk_t, WASM_I32));
  cg_hook_plain(cg, HOOK_HEAP_FREE);
  cg_block_end(cg);
  cg_op(cg, 0x05);
  cg_get(cg, SCR(cg, hk_t, WASM_I32)); cg_load(cg, 0x28, 0, 2);
  cg_get(cg, SCR(cg, hk_t, WASM_I32)); cg_i32(cg, -4); cg_op(cg, 0x6A); cg_load(cg, 0x28, 0, 2); cg_i32(cg, 0x20000000); cg_op(cg, 0x71);
  cg_op(cg, 0x72);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_t, WASM_I32));
  cg_op(cg, 0x10); wasm_buf_leb(&cg->cur->code, (uint32_t) cg->destroy_fn);
  cg_block_end(cg);
  cg_get(cg, SCR(cg, hk_t, WASM_I32)); cg_i32(cg, -8); cg_op(cg, 0x6A); cg_set(cg, SCR(cg, hk_a, WASM_I32));
  cg_get(cg, SCR(cg, hk_a, WASM_I32)); cg_load(cg, 0x28, 0, 2); cg_set(cg, SCR(cg, hk_n, WASM_I32));
  cg_get(cg, SCR(cg, hk_n, WASM_I32)); cg_i32(cg, 256); cg_op(cg, 0x4D);
  cg_if_begin(cg);
  cg_i32(cg, 16); cg_get(cg, SCR(cg, hk_n, WASM_I32)); cg_i32(cg, 3); cg_op(cg, 0x76); cg_i32(cg, 2); cg_op(cg, 0x74);
  cg_op(cg, 0x6A); cg_set(cg, SCR(cg, hk_b, WASM_I32));
  cg_get(cg, SCR(cg, hk_a, WASM_I32)); cg_get(cg, SCR(cg, hk_b, WASM_I32)); cg_load(cg, 0x28, 0, 2); cg_store(cg, 0x36, 4, 2);
  cg_get(cg, SCR(cg, hk_b, WASM_I32)); cg_get(cg, SCR(cg, hk_a, WASM_I32)); cg_store(cg, 0x36, 0, 2);
  cg_op(cg, 0x05);
  cg_get(cg, SCR(cg, hk_t, WASM_I32));
  cg_hook_plain(cg, HOOK_HEAP_FREE);
  cg_block_end(cg);
  cg_block_end(cg);
  cg_block_end(cg);
  cg_block_end(cg);
}

/* box_f64 and unbox_f64 (Heap.as) in place: every number crossing a * boundary goes through them. */
static void cg_inline_box_f64(Codegen *cg) {
  cg_set(cg, SCR(cg, scratch_f, WASM_F64));
  cg_i32(cg, 16);
  cg_inline_alloc(cg);
  cg_tee(cg, SCR(cg, cc_b, WASM_I32));
  cg_i32(cg, 0x424F5831);
  cg_store(cg, 0x36, 0, 2);
  cg_get(cg, SCR(cg, cc_b, WASM_I32));
  cg_get(cg, SCR(cg, scratch_f, WASM_F64));
  cg_store(cg, 0x39, 8, 3);
  cg_get(cg, SCR(cg, cc_b, WASM_I32));
}

static void cg_inline_unbox_f64(Codegen *cg) {
  cg_set(cg, SCR(cg, cc_a, WASM_I32));
  cg_f64(cg, 0.0 / 0.0);
  cg_set(cg, SCR(cg, scratch_f, WASM_F64));
  cg_get(cg, SCR(cg, cc_a, WASM_I32));
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, cc_a, WASM_I32)); cg_load(cg, 0x28, 0, 2); cg_i32(cg, 0x424F5831); cg_op(cg, 0x46);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, cc_a, WASM_I32)); cg_load(cg, 0x28, 4, 2); cg_i32(cg, 1); cg_op(cg, 0x4D);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, cc_a, WASM_I32)); cg_load(cg, 0x2B, 8, 3); cg_set(cg, SCR(cg, scratch_f, WASM_F64));
  cg_op(cg, 0x05);
  cg_get(cg, SCR(cg, cc_a, WASM_I32));
  cg_hook_plain(cg, HOOK_ANY_TO_NUMBER);
  cg_set(cg, SCR(cg, scratch_f, WASM_F64));
  cg_block_end(cg);
  cg_op(cg, 0x05);
  cg_get(cg, SCR(cg, cc_a, WASM_I32));
  cg_hook_plain(cg, HOOK_ANY_TO_NUMBER);
  cg_set(cg, SCR(cg, scratch_f, WASM_F64));
  cg_block_end(cg);
  cg_block_end(cg);
  cg_get(cg, SCR(cg, scratch_f, WASM_F64));
}

static void cg_hook_call(Codegen *cg, int id) {
  if (id == HOOK_BOX_F64) { cg_inline_box_f64(cg); return; }
  if (id == HOOK_UNBOX_F64) { cg_inline_unbox_f64(cg); return; }
  if (id == HOOK_FREE) { cg_inline_free(cg); return; }
  if (id == HOOK_ALLOC) { cg_inline_alloc(cg); return; }
  cg_hook_plain(cg, id);
}

static void cg_hook_plain(Codegen *cg, int id) {
  const HookDef *h = &hook_defs[id];
  if (id == HOOK_RETAIN) { cg_inline_retain(cg); return; }
  if (id == HOOK_RELEASE) { cg_inline_release(cg); return; }
  if (h->args[1]) {
    int tb = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
    cg_set(cg, tb);
    cg_op(cg, 0xB8);
    cg_get(cg, tb);
    cg_op(cg, 0xB8);
  } else if (h->args[0] == 'i') {
    cg_op(cg, 0xB8);
  }
  if (h->guard) {
    /* may run while an exception is pending (matching a catch clause): the helper must not see it */
    int saved = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
    cg_gget(cg, cg->exc_global);
    cg_set(cg, saved);
    cg_i32(cg, 0);
    cg_gset(cg, cg->exc_global);
    cg_call(cg, cg_func_index(cg, NULL, string_from_cstr(h->fn)));
    cg_get(cg, saved);
    cg_gset(cg, cg->exc_global);
  } else {
    cg_call(cg, cg_func_index(cg, NULL, string_from_cstr(h->fn)));
  }
  if (h->ret == 'i') { cg_toint32(cg); }
}

static void cg_call(Codegen *cg, int func_index) {
  if (func_index >= CG_HOOK_BASE && func_index < CG_INTRINSIC_BASE) { cg_hook_call(cg, func_index - CG_HOOK_BASE); return; }
  if (func_index >= CG_INTRINSIC_BASE) { cg_intrinsic(cg, (Intrinsic) (func_index - CG_INTRINSIC_BASE)); return; }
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

/* A field of type int or uint takes four bytes; the value comes out as the f64 of the int, with the conversion noted so that a use that
** wants the i32 can drop it. */
static void cg_field_load(Codegen *cg, Type *ft, int offset) {
  if (ft && (ft->kind == TYPE_INT || ft->kind == TYPE_UINT)) { cg_load(cg, 0x28, offset, 2); cg_cvt_i32(cg, ft->kind == TYPE_UINT); return; }
  if (wasm_type_of(ft) == WASM_F64) { cg_load(cg, 0x2B, offset, 3); }
  else { cg_load(cg, 0x28, offset, 2); }
}

static void cg_toint32(Codegen *cg);

static void cg_field_store(Codegen *cg, Type *ft, int offset) {
  if (ft && (ft->kind == TYPE_INT || ft->kind == TYPE_UINT)) { cg_toint32(cg); cg_store(cg, 0x36, offset, 2); return; }
  if (wasm_type_of(ft) == WASM_F64) { cg_store(cg, 0x39, offset, 3); }
  else { cg_store(cg, 0x36, offset, 2); }
}

static void cg_retain(Codegen *cg) {
  /* a constant below the heap is not a reference */
  if (cg_last_ins(cg, LI_CONST) && cg->cur->code.p[cg->li_pos] == 0x41 && cg->li_idx >= 0 && cg->li_idx < 65536) { return; }
  cg_call(cg, cg->import_retain);
}

static int cg_int_like(Type *t) {
  return t && (t->kind == TYPE_INT || t->kind == TYPE_UINT || t->kind == TYPE_BOOL);
}

static int cg_nonan(Node *e) {
  return e->type == NODE_NUMBER || cg_int_like((Type*) e->stype);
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

static unsigned char cg_arith_op(TokenType op, unsigned char wt);

/* Emits a binary arithmetic/bitwise operator; stack holds both operands as `wt`. */
static void cg_binop(Codegen *cg, TokenType op, unsigned char wt) {
  if (wt == WASM_F64) {
    if (op == TOK_MOD) { cg_fmod(cg); return; }
    if (cg_is_bitop(op)) {
      cg_set(cg, SCR(cg, fmod_b, WASM_F64));
      cg_toint32(cg);
      cg_get(cg, SCR(cg, fmod_b, WASM_F64));
      cg_toint32(cg);
      cg_op(cg, cg_arith_op(op, WASM_I32));
      cg_op(cg, op == TOK_USHR ? 0xB8 : 0xB7);
      return;
    }
  }
  cg_op(cg, cg_arith_op(op, wt));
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
  if (op == TOK_MOD) { return 0x6F; }
  if (op == TOK_AND) { return 0x71; }
  if (op == TOK_OR)  { return 0x72; }
  if (op == TOK_XOR) { return 0x73; }
  if (op == TOK_SHL) { return 0x74; }
  if (op == TOK_SHR) { return 0x75; }
  return 0x76;
}

/* Converts the value on the stack (static type t) to a String for concatenation. */
static void cg_to_string(Codegen *cg, Type *t, unsigned char wt) {
  if (t && t->kind == TYPE_STRING) { return; }
  if (t && t->kind == TYPE_NULL) {
    cg_op(cg, 0x1A);
    cg_i32(cg, cg_string(cg, GetStr("null")));
    return;
  }
  if (wt == WASM_F64) { cg_call(cg, cg->import_numstr); cg_note(cg, &t_string); return; }
  if (t && t->kind == TYPE_BOOL) {
    cg_set(cg, SCR(cg, vtmp, WASM_I32));
    cg_i32(cg, cg_string(cg, GetStr("true")));
    cg_i32(cg, cg_string(cg, GetStr("false")));
    cg_get(cg, SCR(cg, vtmp, WASM_I32));
    cg_op(cg, 0x1B);
    return;
  }
  cg_call(cg, cg_func_index(cg, NULL, GetStr("__str")));
}

/* Temporaries: a fresh value (call result, new, literal, box, concatenation) is kept in a pool local and
   holds one reference until its statement ends, so a callee that retains and releases it cannot free it
   under the caller. Whatever the statement stored has its own references and survives the release. */
/* Whether freeing an instance has work to do besides returning the block: a dispose method or a reference
   field (the property bag is set up lazily and raises the flag itself). The answer is stored in the first word of the header. */
static int cg_needs_destroy(Type *t) {
  Type *c;
  if (t && class_find_method(t, GetStr("dispose"))) { return 1; }
  for (c = t; c && c->info; c = c->info->super) {
    int j;
    for (j = 0; j < c->info->field_count; j++) {
      Field *f = &c->info->fields[j];
      if ((f->flags & MOD_STATIC) || !is_ref_type(f->type)) { continue; }
      if (string_equal_cstr(f->name, "__dyn")) { continue; }
      return 1;
    }
  }
  return 0;
}

/* A constructor that never lets `this` escape (no calls, no bare this, no closures) cannot free the new object
   under itself, so `new` can skip the construction reference. */
static int cb_this_escapes(Node *n, void *ud) {
  int *bad = ud;
  switch (n->type) {
    case NODE_CALL: case NODE_FUNCTION: case NODE_THIS: case NODE_SUPER: *bad = 1; return 1;
    case NODE_MEMBER:
      if (n->as.member.obj && n->as.member.obj->type == NODE_THIS) { return 1; }
      return 0;
    default: return 0;
  }
}

static int cg_ctor_simple(Type *t) {
  Type *c;
  for (c = t; c && c->info; c = c->info->super) {
    Method *m = class_find_method(c, c->name);
    int bad = 0, j;
    if (m && m->decl && m->owner == c) { ast_walk(m->decl->as.function.body, cb_this_escapes, &bad); }
    for (j = 0; j < c->info->field_count && !bad; j++) {
      Field *f = &c->info->fields[j];
      if (!(f->flags & MOD_STATIC) && f->init) { ast_walk(f->init, cb_this_escapes, &bad); }
    }
    if (bad) { return 0; }
  }
  return 1;
}

static void cg_note(Codegen *cg, Type *t) {
  if (cg->ntmp >= 32 || !is_ref_type(t)) { return; }
  if (cg->npool <= cg->ntmp) {
    cg->pool[cg->npool++] = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
  }
  cg->pool_type[cg->ntmp] = t;
  cg_tee(cg, cg->pool[cg->ntmp]);
  cg_retain(cg);
  cg->ntmp++;
}

static void cg_flush_from(Codegen *cg, int base, int zero) {
  int i;
  for (i = cg->ntmp - 1; i >= base; i--) {
    int l = cg->pool[i];
    cg_get(cg, l);
    cg_if_begin(cg);
    cg_get(cg, l);
    cg_release_value(cg, cg->pool_type[i]);
    cg_block_end(cg);
    if (zero) { cg_i32(cg, 0); cg_set(cg, l); }
  }
}

static void cg_flush(Codegen *cg, int base) {
  cg_flush_from(cg, base, 1);
  cg->ntmp = base;
}

/* A result nobody uses: freed on the spot when it is a fresh value. */
static void cg_discard(Codegen *cg, Type *t) {
  cg_set(cg, SCR(cg, cc_a, WASM_I32));
  cg_get(cg, SCR(cg, cc_a, WASM_I32)); cg_heap_base(cg); cg_op(cg, 0x4F);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, cc_a, WASM_I32)); cg_i32(cg, -4); cg_op(cg, 0x6A); cg_load(cg, 0x28, 0, 2);
  cg_i32(cg, (int) 0x9FFFFFFFu); cg_op(cg, 0x71); cg_i32(cg, (int) 0x80000000u); cg_op(cg, 0x46);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, cc_a, WASM_I32));
  cg_release_value(cg, t);
  cg_block_end(cg);
  cg_block_end(cg);
}

static void cg_clear_pool(Codegen *cg) {
  int i;
  for (i = 0; i < cg->npool; i++) { cg_i32(cg, 0); cg_set(cg, cg->pool[i]); }
}

/* A name the compiler marked with a leading '!' (a property written from another package) is looked up through the
** "Out" variant of the run-time function, which only finds public members. */
static int cg_dyn_fn(Codegen *cg, String name, const char *base) {
  if (name.size && name.c_str[0] == '!') { return cg_func_index(cg, NULL, string_concat(string_from_cstr(base), GetStr("Out"))); }
  return cg_func_index(cg, NULL, string_from_cstr(base));
}

static String cg_dyn_key(String name) {
  return name.size && name.c_str[0] == '!' ? string_from_parts(name.c_str + 1, name.size - 1) : name;
}

static void cg_concat(Codegen *cg) {
  cg_call(cg, cg->import_concat);
  cg_note(cg, &t_string);
}

/* a op b on two untyped values, both boxed on the stack: the lib decides at run time (text for +, numbers otherwise). */
static unsigned char cg_dyn_arith(Codegen *cg, TokenType op) {
  static const TokenType ops[] = { TOK_SUB, TOK_MUL, TOK_DIV, TOK_MOD, TOK_AND, TOK_OR, TOK_XOR, TOK_SHL, TOK_SHR, TOK_USHR };
  int k;
  if (op == TOK_ADD) {
    cg_call(cg, cg_func_index(cg, NULL, GetStr("__dynAdd")));
  } else {
    for (k = 0; k < 9 && ops[k] != op; k++) {}
    cg_f64(cg, k);
    cg_call(cg, cg_func_index(cg, NULL, GetStr("__dynOp")));
  }
  cg_note(cg, &t_any);
  cg_exc_check(cg);
  return WASM_I32;
}

static unsigned char cg_combine(Codegen *cg, Type *target, Type *vtype, TokenType bop,
    unsigned char wt, int compound) {
  if (!compound) { return cg_coerce_to(cg, vtype, target); }
  if (target && target->kind == TYPE_ANY) {
    if (vtype && vtype->kind != TYPE_ANY) { cg_coerce_to(cg, vtype, &t_any); }
    return cg_dyn_arith(cg, bop);
  }
  if (target && target->kind == TYPE_STRING && bop == TOK_ADD) {
    cg_to_string(cg, vtype, wt);
    cg_concat(cg);
    return WASM_I32;
  }
  if (vtype && vtype->kind == TYPE_ANY) {
    cg_call(cg, cg->import_unbox_f64);
    wt = WASM_F64;
  }
  cg_convert(cg, wt, wasm_type_of(target));
  cg_binop(cg, bop, wasm_type_of(target));
  if (target && (target->kind == TYPE_INT || target->kind == TYPE_UINT) && !cg->no_wrap) {
    cg_wrap_int(cg, target->kind == TYPE_UINT);
  }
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
    cg_get(cg, SCR(cg, vtmp2, WASM_I32));
    cg_load(cg, 0x28, 4, 2);
    cg_i32(cg, o->info ? o->info->id : 0);
    cg_op(cg, 0x46);
    if (!first) { cg_op(cg, 0x72); }
    first = 0;
  }
  if (first) { cg_i32(cg, 0); }
}

/* Locals captured by a closure live in heap cells; the local holds the cell pointer. */
static void cg_local_get(Codegen *cg, CGLocal *l) {
  cg_get(cg, l->index);
  if (l->narrow) { cg_cvt_i32(cg, l->is_uint); return; }
  if (!l->is_cell) { return; }
  if (l->wtype == WASM_F64) { cg_load(cg, 0x2B, CG_CELL_VALUE, 3); }
  else { cg_load(cg, 0x28, CG_CELL_VALUE, 2); }
}

static void cg_local_set(Codegen *cg, CGLocal *l) {
  int tmp;
  if (l->narrow) {
    if (!cg_drop_cvt(cg)) { cg_toint32(cg); }
    cg_set(cg, l->index);
    return;
  }
  if (!l->is_cell) { cg_set(cg, l->index); return; }
  tmp = l->wtype == WASM_F64 ? SCR(cg, cell_tmp_f, WASM_F64) : SCR(cg, cell_tmp_i, WASM_I32);
  cg_set(cg, tmp);
  cg_get(cg, l->index);
  cg_get(cg, tmp);
  if (l->wtype == WASM_F64) { cg_store(cg, 0x39, CG_CELL_VALUE, 3); }
  else { cg_store(cg, 0x36, CG_CELL_VALUE, 2); }
}

static void cg_local_tee(Codegen *cg, CGLocal *l) {
  if (l->narrow) {
    if (!cg_drop_cvt(cg)) { cg_toint32(cg); }
    cg_tee(cg, l->index);
    cg_cvt_i32(cg, l->is_uint);
    return;
  }
  if (!l->is_cell) { cg_tee(cg, l->index); return; }
  cg_local_set(cg, l);
  cg_local_get(cg, l);
}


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
    cg->labels[cg->nlabels++] = 0;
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
    if (has_this) { cg_get(cg, 0); cg_load(cg, 0x28, 20, 2); }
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
  unsigned char params[16];
  int np = 1, i, ti;
  int has_result = 0;
  unsigned char result = 0;
  if ((m->flags & MOD_STATIC) || m->slot < 0 || !m->decl || (m->owner && m->owner->value_of)) { cg_call(cg, m->func_index); return; }
  if (m->func_index >= 0 && !cg_overridden(cg, m)) { if (!cg_try_inline_stack(cg, m->func_index)) { cg_call(cg, m->func_index); } return; }
  params[0] = WASM_I32;
  for (i = 0; i < m->decl->as.function.params.count && np < 16; i++) {
    params[np++] = wasm_type_from_name(m->decl->as.function.params.items[i]->as.param.type);
  }
  if (m->decl->as.function.rettype.size && !string_equal_cstr(m->decl->as.function.rettype, "void")) {
    has_result = 1;
    result = wasm_type_from_name(m->decl->as.function.rettype);
  }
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
        if (ot && (ot->kind == TYPE_ANY || (fi < 0 && ot->kind == TYPE_CLASS && ot->info && ot->info->dynamic)) && !compound) {
          int di = cg_func_index(cg, NULL, GetStr("__dynSet"));
          Type *it = (Type*) target->as.index.index->stype;
          Type *vt = (Type*) n->as.assign.value->stype;
          int vl = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
          cg_expr(cg, target->as.index.obj);
          cg_expr(cg, target->as.index.index);
          if (it && it->kind != TYPE_ANY) { cg_coerce_to(cg, it, &t_any); }
          cg_expr(cg, n->as.assign.value);
          if (vt && vt->kind != TYPE_ANY) { cg_coerce_to(cg, vt, &t_any); }
          cg_tee(cg, vl);
          cg_call(cg, di);
          cg_exc_check(cg);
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
      if (n->as.unary.operand->stype && ((Type*) n->as.unary.operand->stype)->kind == TYPE_ANY) {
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
      cg->labels[cg->nlabels++] = 0;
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
      cg->labels[cg->nlabels++] = 0;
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
            cg->labels[cg->nlabels++] = 0;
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
      if (callee->type == NODE_IDENT && (string_equal_cstr(callee->as.ident.name, "__reflect_get") ||
          string_equal_cstr(callee->as.ident.name, "__reflect_set") ||
          string_equal_cstr(callee->as.ident.name, "__reflect_names") ||
          string_equal_cstr(callee->as.ident.name, "__reflect_all") ||
          string_equal_cstr(callee->as.ident.name, "__reflect_flags"))) {
        int which = string_equal_cstr(callee->as.ident.name, "__reflect_get") ? 0
          : (string_equal_cstr(callee->as.ident.name, "__reflect_set") ? 1 :
            (string_equal_cstr(callee->as.ident.name, "__reflect_names") ? 2 :
              (string_equal_cstr(callee->as.ident.name, "__reflect_all") ? 3 : 4)));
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
      if (callee->type == NODE_IDENT && string_equal_cstr(callee->as.ident.name, "__retain_t")) {
        Type *at = (Type*) n->as.call.args.items[0]->stype;
        unsigned char wt = cg_expr(cg, n->as.call.args.items[0]);
        if (is_ref_type(at)) { cg_retain(cg); }
        return wt;
      }
      if (callee->type == NODE_IDENT && string_equal_cstr(callee->as.ident.name, "__release_t")) {
        Type *at = (Type*) n->as.call.args.items[0]->stype;
        cg_expr(cg, n->as.call.args.items[0]);
        if (is_ref_type(at)) { cg_release_value(cg, at); }
        else { cg_op(cg, 0x1A); }
        cg_i32(cg, 0);
        return WASM_I32;
      }
      if (callee->type == NODE_IDENT &&
          string_equal_cstr(callee->as.ident.name, "__cell_load")) {
        unsigned char wt = wasm_type_of((Type*) n->stype);
        cg_expr_i(cg, n->as.call.args.items[0]);
        if (wt == WASM_F64) { cg_load(cg, 0x2B, 0, 3); }
        else { cg_load(cg, 0x28, 0, 2); }
        cg->check_pos = (int) cg->cur->code.len;
        return wt;
      }
      if (callee->type == NODE_IDENT &&
          string_equal_cstr(callee->as.ident.name, "__replace_t")) {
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
          string_equal_cstr(callee->as.ident.name, "__cell_store")) {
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
        if (!numeric) {
          lit.as.array.items = n->as.new_.args;
          return cg_expr(cg, &lit);
        } else {
          int resize = cg_func_index(cg, ct, GetStr("__set_length"));
          int al = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
          cg_expr(cg, &lit);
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
      int bidx, lidx, base;
      cg_block_begin(cg, 0); bidx = cg->nlabels - 1;
      cg_block_begin(cg, 1); lidx = cg->nlabels - 1;
      cg_push_brk(cg, bidx);
      cg_push_cont(cg, lidx);
      cg_stmt(cg, n->as.do_.body);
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
          int fi = get ? cg_func_index(cg, get->owner, get->name) : -1;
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
          if (cg->nlocals == cg->clocals) {
            cg->clocals = cg->clocals ? cg->clocals * 2 : CG_LOCALS_MIN;
            cg->locals = realloc(cg->locals, sizeof(CGLocal) * (size_t) cg->clocals);
          }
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
      int t = cg_find_jump(cg->brk, cg->brk_name, cg->nbrk, n->as.jump.label);
      if (t >= 0) { cg_br(cg, t); }
      else { cg_error(cg, n, n->as.jump.label.size ? "unknown label in break" : "break outside loop"); }
      return 0;
    }
    case NODE_CONTINUE: {
      int t = cg_find_jump(cg->cont, cg->cont_name, cg->ncont, n->as.jump.label);
      if (t >= 0) { cg_br(cg, t); }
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
  int nparams = 0;
  int has_result = 0;
  unsigned char result = 0;
  int type_idx;
  int has_this = owner && !(fn->as.function.flags & MOD_STATIC) ? 1 : 0;
  int i;
  if (has_this) { params[nparams++] = cg_this_wtype(owner); }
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
  int nparams = 0;
  int has_result = 0;
  unsigned char result = 0;
  int has_this = owner && !(fn->as.function.flags & MOD_STATIC) ? 1 : 0;
  int i;

  if (has_this) { params[nparams++] = cg_this_wtype(owner); }
  for (i = 0; i < fn->as.function.params.count && nparams < 16; i++) {
    params[nparams++] = wasm_type_from_name(fn->as.function.params.items[i]->as.param.type);
  }
  if (fn->as.function.rettype.size &&
      !string_equal_cstr(fn->as.function.rettype, "void")) {
    has_result = 1;
    result = wasm_type_from_name(fn->as.function.rettype);
  }
  cg_begin_function(cg, wasm_index, nparams);
  cg->cur_ret = (Type*) fn->stype;
  cg->cur_has_result = has_result;
  cg->cur_ret_wtype = result;
  cg->cur_is_closure = 0;
  if (has_this) {
    if (cg->nlocals == cg->clocals) {
      cg->clocals = cg->clocals ? cg->clocals * 2 : CG_LOCALS_MIN;
      cg->locals = realloc(cg->locals, sizeof(CGLocal) * (size_t) cg->clocals);
    }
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
    if (cg->nlocals == cg->clocals) {
      cg->clocals = cg->clocals ? cg->clocals * 2 : CG_LOCALS_MIN;
      cg->locals = realloc(cg->locals, sizeof(CGLocal) * (size_t) cg->clocals);
    }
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
