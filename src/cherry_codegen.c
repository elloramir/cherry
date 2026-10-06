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
/* Pointers to locals are held while an expression is generated, and writing a body at a call adds locals: the array never moves. */
#define CG_LOCALS_MAX 8192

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

#include "codegen/cherry_cg_emit.c"
#include "codegen/cherry_cg_runtime.c"
#include "codegen/cherry_cg_closure.c"
#include "codegen/cherry_cg_expr.c"
#include "codegen/cherry_cg_stmt.c"
#include "codegen/cherry_cg_inline.c"
#include "codegen/cherry_cg_entry.c"
