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

#include <stdarg.h>
#include <stdio.h>
#include <string.h>

typedef enum {
  TYPE_VOID, TYPE_BOOL, TYPE_INT, TYPE_UINT, TYPE_NUMBER,
  TYPE_STRING, TYPE_OBJECT, TYPE_FUNCTION, TYPE_ARRAY,
  TYPE_NULL, TYPE_CLASS, TYPE_UNKNOWN, TYPE_ANY
} TypeKind;

typedef struct Type Type;
typedef struct ClassInfo ClassInfo;
typedef struct Field Field;
typedef struct Method Method;

struct Field {
  String name;
  Type *type;
  int offset;
  int flags;
  int global_index;
  int has_const;
  double const_value;
  Node *init;
  Node *decl;
  Type *owner;
};

struct Method {
  String name;
  Type *type;
  Node *decl;
  Node *pkgnode;
  int flags;
  int slot;
  int func_index;
  Type *owner;
};

struct ClassInfo {
  Type *type;
  Type *super;
  Field *fields;
  int field_count;
  int field_cap;
  Method *methods;
  int method_count;
  int method_cap;
  int size;
  int id;
  int vtable_base;
  int vtable_size;
  int is_interface;
  int dynamic;
  int structured;
  Node *node;
  Node *pkgnode;
  Type **ifaces;
  int iface_count;
  int iface_cap;
};

struct Type {
  TypeKind kind;
  String name;
  ClassInfo *info;
  String pkg;
  Type *value_of;
  int is_lib;
  int declared;
  int line;
};

typedef enum { SYM_VAR, SYM_CONST, SYM_PARAM, SYM_FUNC, SYM_CLASS } SymKind;

typedef struct Symbol {
  String name;
  SymKind kind;
  Type *type;
  Node *decl;
  Node *pkgnode;
  int flags;
} Symbol;

typedef struct Scope {
  struct Scope *parent;
  Symbol **syms;
  int count;
  int cap;
  int is_var_scope;
  int open_mark;
} Scope;

/* The Object class: root of every class, and where interfaces find toString() and friends. */
static Type *g_object_type;

typedef struct PendingInst {
  Type *t;
  Node *tmpl;
  Node *pkg;
  String arg;
} PendingInst;

typedef struct Sema {
  Arena *arena;
  const char *filename;
  Scope *scope;
  Type **types;
  int type_count;
  int type_cap;
  Type *ret;
  Type *self;
  String *slots;
  int nslots;
  int cslots;
  Node **templates;
  int ntemplates;
  int ctem;
  NodeList *cur_tp;
  String *cur_ta;
  Type *elem_type;
  int errors;
  int fn_depth;
  int in_callee;
  int in_lib;
  int cur_line;
  Node *cur_pkgnode;
  String cur_pkg;
  String *imports;
  int nimports;
  String *pkg_defs;
  int npkg_defs;
  int cpkg_defs;
  String *ns_names;
  int nns;
  int cns;
  String *open_ns;
  int nopen;
  int copen;
  Node **tmpl_pkg;
  int in_decl;
  int in_static;
  int in_ctor;
  int in_assign_target;
  int ambiguous;
  int quiet;
  struct InferSet *collect;
  int collect_init_only;
  PendingInst *pending;
  int npending;
  int cpending;
} Sema;

NodeList sema_inst_list;

static Type t_void    = { TYPE_VOID,     GetStr("void"), NULL };
static Type t_bool    = { TYPE_BOOL,     GetStr("Boolean"), NULL };
static Type t_int     = { TYPE_INT,      GetStr("int"), NULL };
static Type t_uint    = { TYPE_UINT,     GetStr("uint"), NULL };
static Type t_number  = { TYPE_NUMBER,   GetStr("Number"), NULL };
static Type t_string  = { TYPE_STRING,   GetStr("String"), NULL };
static Type t_object  = { TYPE_OBJECT,   GetStr("Object"), NULL };
static Type t_func    = { TYPE_FUNCTION, GetStr("Function"), NULL };
static Type t_array   = { TYPE_ARRAY,    GetStr("Array"), NULL };
static Type t_null    = { TYPE_NULL,     GetStr("null"), NULL };
static Type t_unknown = { TYPE_UNKNOWN,  GetStr("*"), NULL };
static Type t_any     = { TYPE_ANY,      GetStr("*"), NULL };

static Type* sema_expr(Sema *s, Node *n);
static Type* sema_expr_impl(Sema *s, Node *n);

#include "sema/cherry_sema_types.c"
#include "sema/cherry_sema_scope.c"
#include "sema/cherry_sema_member.c"
#include "sema/cherry_sema_decl.c"
#include "sema/cherry_sema_expr.c"
#include "sema/cherry_sema_layout.c"
