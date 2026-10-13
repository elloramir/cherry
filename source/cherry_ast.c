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

typedef enum {
  NODE_PROGRAM, NODE_PACKAGE, NODE_IMPORT, NODE_USENS, NODE_NAMESPACE,
  NODE_CLASS, NODE_INTERFACE, NODE_FUNCTION,
  NODE_VAR, NODE_VARDECL, NODE_PARAM,
  NODE_BLOCK, NODE_EXPRSTMT, NODE_IF, NODE_WHILE, NODE_DO, NODE_FOR,
  NODE_FORIN, NODE_SWITCH, NODE_CASE, NODE_BREAK, NODE_CONTINUE,
  NODE_RETURN, NODE_THROW, NODE_TRY, NODE_CATCH, NODE_LABEL,
  NODE_NUMBER, NODE_STRING, NODE_BOOL, NODE_NULL, NODE_IDENT,
  NODE_THIS, NODE_SUPER,
  NODE_UNARY, NODE_UPDATE, NODE_BINARY, NODE_LOGICAL, NODE_ASSIGN,
  NODE_COND, NODE_SEQ, NODE_ARRAY, NODE_OBJECT, NODE_PROPERTY,
  NODE_CALL, NODE_NEW, NODE_MEMBER, NODE_INDEX,
  NODE_COUNT
} NodeType;

enum {
  MOD_PUBLIC    = 1 << 0,
  MOD_PRIVATE   = 1 << 1,
  MOD_PROTECTED = 1 << 2,
  MOD_INTERNAL  = 1 << 3,
  MOD_STATIC    = 1 << 4,
  MOD_FINAL     = 1 << 5,
  MOD_OVERRIDE  = 1 << 6,
  MOD_DYNAMIC   = 1 << 7,
  MOD_NATIVE    = 1 << 8,
  MOD_GET       = 1 << 9,
  MOD_SET       = 1 << 10,
  MOD_CONST     = 1 << 11,
};

typedef struct Node Node;
typedef struct NodeList {
  Node **items;
  int count;
  int cap;
} NodeList;

struct Node {
  NodeType type;
  int line;
  int file;
  int is_lib;
  const char *doc;
  int doc_length;
  int is_closure;
  int is_cast;
  int dyn;
  int leaf;
  int inl;
  int inl_size;
  int known_call;
  void *infer;
  int infer_off;
  void *stype;
  void *rtype;
  union {
    struct { NodeList body; } program;
    struct { String name; Node *body; int flags; } package;
    struct { String name; } import;
    struct { String name; NodeList tparams; Node *superclass; NodeList interfaces; Node *body; int flags; } class_;
    struct { String name; NodeList tparams; NodeList extends; Node *body; int flags; } interface_;
    struct { String name; NodeList params; String rettype; Node *body; int flags; } function;
    struct { NodeList decls; int flags; } var;
    struct { String name; String type; Node *init; } vardecl;
    struct { String name; String type; Node *value; int rest; } param;
    struct { NodeList stmts; } block;
    struct { Node *expr; } exprstmt;
    struct { Node *cond; Node *then_; Node *else_; } if_;
    struct { Node *cond; Node *body; } while_;
    struct { Node *body; Node *cond; } do_;
    struct { Node *init; Node *cond; Node *update; Node *body; } for_;
    struct { Node *decl; Node *iter; Node *body; int each; } forin;
    struct { Node *disc; NodeList cases; } switch_;
    struct { Node *test; NodeList body; } case_;
    struct { String label; } jump;
    struct { Node *value; } ret;
    struct { Node *value; } throw_;
    struct { Node *body; NodeList catches; Node *finally_; } try_;
    struct { String name; String type; Node *body; int slot; } catch_;
    struct { Node *target; String name; } label;
    struct { double value; } number;
    struct { String value; } string;
    struct { int value; } bool_;
    struct { String name; } ident;
    struct { TokenType op; Node *operand; int prefix; } unary;
    struct { TokenType op; Node *left; Node *right; } binary;
    struct { TokenType op; Node *target; Node *value; } assign;
    struct { Node *cond; Node *then_; Node *else_; } cond;
    struct { NodeList items; } seq;
    struct { NodeList items; String vtype; } array;
    struct { NodeList props; } object;
    struct { String key; Node *value; } property;
    struct { Node *callee; NodeList args; } call;
    struct { Node *callee; NodeList args; } new_;
    struct { Node *obj; String name; } member;
    struct { Node *obj; Node *index; } index;
  } as;
};

static const char *node_names[] = {
  [NODE_PROGRAM]   = "program",
  [NODE_PACKAGE]   = "package",
  [NODE_IMPORT]    = "import",
  [NODE_USENS]     = "use-namespace",
  [NODE_NAMESPACE] = "namespace",
  [NODE_CLASS]     = "class",
  [NODE_INTERFACE] = "interface",
  [NODE_FUNCTION]  = "function",
  [NODE_VAR]       = "var",
  [NODE_VARDECL]   = "decl",
  [NODE_PARAM]     = "param",
  [NODE_BLOCK]     = "block",
  [NODE_EXPRSTMT]  = "exprstmt",
  [NODE_IF]        = "if",
  [NODE_WHILE]     = "while",
  [NODE_DO]        = "do",
  [NODE_FOR]       = "for",
  [NODE_FORIN]     = "forin",
  [NODE_SWITCH]    = "switch",
  [NODE_CASE]      = "case",
  [NODE_BREAK]     = "break",
  [NODE_CONTINUE]  = "continue",
  [NODE_RETURN]    = "return",
  [NODE_THROW]     = "throw",
  [NODE_TRY]       = "try",
  [NODE_CATCH]     = "catch",
  [NODE_LABEL]     = "label",
  [NODE_NUMBER]    = "number",
  [NODE_STRING]    = "string",
  [NODE_BOOL]      = "bool",
  [NODE_NULL]      = "null",
  [NODE_IDENT]     = "ident",
  [NODE_THIS]      = "this",
  [NODE_SUPER]     = "super",
  [NODE_UNARY]     = "unary",
  [NODE_UPDATE]    = "update",
  [NODE_BINARY]    = "binary",
  [NODE_LOGICAL]   = "logical",
  [NODE_ASSIGN]    = "assign",
  [NODE_COND]      = "cond",
  [NODE_SEQ]       = "seq",
  [NODE_ARRAY]     = "array",
  [NODE_OBJECT]    = "object",
  [NODE_PROPERTY]  = "property",
  [NODE_CALL]      = "call",
  [NODE_NEW]       = "new",
  [NODE_MEMBER]    = "member",
  [NODE_INDEX]     = "index",
};

const char *ast_files[1024];
int ast_nfiles;
int ast_cur_file;

int ast_add_file(const char *name) {
  if (ast_nfiles == 0) { ast_nfiles = 1; }
  if (ast_nfiles == 1024) { return 0; }
  ast_files[ast_nfiles] = strdup(name);
  return ast_nfiles++;
}

void ast_reset_files(void) {
  int i;
  for (i = 1; i < ast_nfiles; i++) { free((void*) ast_files[i]); }
  ast_nfiles = 0;
  ast_cur_file = 0;
}

const char* ast_file_of(const Node *n, const char *fallback) {
  return n && n->file > 0 && n->file < ast_nfiles ? ast_files[n->file] : fallback;
}

Node* node_new(Arena *a, NodeType type, int line) {
  Node *n = arena_alloc(a, sizeof(Node), ARENA_ALIGN);
  memset(n, 0, sizeof(Node));
  n->type = type;
  n->line = line;
  n->file = ast_cur_file;
  return n;
}

void nodelist_push(Arena *a, NodeList *l, Node *n) {
  if (l->count == l->cap) {
    int cap = l->cap ? l->cap * 2 : 4;
    Node **items = arena_alloc(a, sizeof(Node*) * (size_t) cap, ARENA_ALIGN);
    if (l->count) { memcpy(items, l->items, sizeof(Node*) * (size_t) l->count); }
    l->items = items;
    l->cap = cap;
  }
  l->items[l->count++] = n;
}

static void print_str(String s) {
  printf("%.*s", (int) s.size, s.c_str ? s.c_str : "");
}

static void indent(int depth) {
  while (depth--) { printf("  "); }
}

static void dump(Node *n, int depth);

static void dump_list(NodeList *l, int depth) {
  int i;
  for (i = 0; i < l->count; i++) { dump(l->items[i], depth); }
}

static void dump(Node *n, int depth) {
  if (!n) { return; }
  indent(depth);
  printf("%s", node_names[n->type]);

  switch (n->type) {
    case NODE_PACKAGE:
      printf(" "); print_str(n->as.package.name);
      break;
    case NODE_IMPORT:
    case NODE_USENS:
    case NODE_NAMESPACE:
      printf(" "); print_str(n->as.import.name);
      break;
    case NODE_CLASS:
      printf(" "); print_str(n->as.class_.name);
      break;
    case NODE_INTERFACE:
      printf(" "); print_str(n->as.interface_.name);
      break;
    case NODE_FUNCTION:
      printf(" "); print_str(n->as.function.name);
      if (n->as.function.rettype.size) { printf(" :"); print_str(n->as.function.rettype); }
      break;
    case NODE_VARDECL:
      printf(" "); print_str(n->as.vardecl.name);
      if (n->as.vardecl.type.size) { printf(" :"); print_str(n->as.vardecl.type); }
      break;
    case NODE_PARAM:
      printf(" "); print_str(n->as.param.name);
      if (n->as.param.type.size) { printf(" :"); print_str(n->as.param.type); }
      break;
    case NODE_BREAK: case NODE_CONTINUE:
      if (n->as.jump.label.size) { printf(" "); print_str(n->as.jump.label); }
      break;
    case NODE_LABEL:
      printf(" "); print_str(n->as.label.name);
      break;
    case NODE_NUMBER:
      printf(" %g", n->as.number.value);
      break;
    case NODE_STRING:
      printf(" \""); print_str(n->as.string.value); printf("\"");
      break;
    case NODE_BOOL:
      printf(" %s", n->as.bool_.value ? "true" : "false");
      break;
    case NODE_IDENT:
      printf(" "); print_str(n->as.ident.name);
      break;
    case NODE_UNARY: case NODE_UPDATE:
      printf(" %s%s", n->as.unary.prefix ? "prefix " : "",
             token_type_name(n->as.unary.op));
      break;
    case NODE_BINARY: case NODE_LOGICAL:
      printf(" %s", token_type_name(n->as.binary.op));
      break;
    case NODE_ASSIGN:
      printf(" %s", token_type_name(n->as.assign.op));
      break;
    case NODE_MEMBER:
      printf(" ."); print_str(n->as.member.name);
      break;
    case NODE_PROPERTY:
      print_str(n->as.property.key);
      break;
    default:
      break;
  }
  printf("\n");

  switch (n->type) {
    case NODE_PROGRAM:   dump_list(&n->as.program.body, depth + 1); break;
    case NODE_PACKAGE:   dump(n->as.package.body, depth + 1); break;
    case NODE_CLASS:
      dump(n->as.class_.superclass, depth + 1);
      dump_list(&n->as.class_.interfaces, depth + 1);
      dump(n->as.class_.body, depth + 1);
      break;
    case NODE_INTERFACE:
      dump_list(&n->as.interface_.extends, depth + 1);
      dump(n->as.interface_.body, depth + 1);
      break;
    case NODE_FUNCTION:
      dump_list(&n->as.function.params, depth + 1);
      dump(n->as.function.body, depth + 1);
      break;
    case NODE_VAR:       dump_list(&n->as.var.decls, depth + 1); break;
    case NODE_VARDECL:   dump(n->as.vardecl.init, depth + 1); break;
    case NODE_PARAM:     dump(n->as.param.value, depth + 1); break;
    case NODE_BLOCK:     dump_list(&n->as.block.stmts, depth + 1); break;
    case NODE_EXPRSTMT:  dump(n->as.exprstmt.expr, depth + 1); break;
    case NODE_IF:
      dump(n->as.if_.cond, depth + 1);
      dump(n->as.if_.then_, depth + 1);
      dump(n->as.if_.else_, depth + 1);
      break;
    case NODE_WHILE:
      dump(n->as.while_.cond, depth + 1);
      dump(n->as.while_.body, depth + 1);
      break;
    case NODE_DO:
      dump(n->as.do_.body, depth + 1);
      dump(n->as.do_.cond, depth + 1);
      break;
    case NODE_FOR:
      dump(n->as.for_.init, depth + 1);
      dump(n->as.for_.cond, depth + 1);
      dump(n->as.for_.update, depth + 1);
      dump(n->as.for_.body, depth + 1);
      break;
    case NODE_FORIN:
      dump(n->as.forin.decl, depth + 1);
      dump(n->as.forin.iter, depth + 1);
      dump(n->as.forin.body, depth + 1);
      break;
    case NODE_SWITCH:
      dump(n->as.switch_.disc, depth + 1);
      dump_list(&n->as.switch_.cases, depth + 1);
      break;
    case NODE_CASE:
      dump(n->as.case_.test, depth + 1);
      dump_list(&n->as.case_.body, depth + 1);
      break;
    case NODE_RETURN:    dump(n->as.ret.value, depth + 1); break;
    case NODE_THROW:     dump(n->as.throw_.value, depth + 1); break;
    case NODE_TRY:
      dump(n->as.try_.body, depth + 1);
      dump_list(&n->as.try_.catches, depth + 1);
      dump(n->as.try_.finally_, depth + 1);
      break;
    case NODE_CATCH:
      dump(n->as.catch_.body, depth + 1);
      break;
    case NODE_LABEL:     dump(n->as.label.target, depth + 1); break;
    case NODE_UNARY: case NODE_UPDATE:
      dump(n->as.unary.operand, depth + 1);
      break;
    case NODE_BINARY: case NODE_LOGICAL:
      dump(n->as.binary.left, depth + 1);
      dump(n->as.binary.right, depth + 1);
      break;
    case NODE_ASSIGN:
      dump(n->as.assign.target, depth + 1);
      dump(n->as.assign.value, depth + 1);
      break;
    case NODE_COND:
      dump(n->as.cond.cond, depth + 1);
      dump(n->as.cond.then_, depth + 1);
      dump(n->as.cond.else_, depth + 1);
      break;
    case NODE_SEQ:       dump_list(&n->as.seq.items, depth + 1); break;
    case NODE_ARRAY:     dump_list(&n->as.array.items, depth + 1); break;
    case NODE_OBJECT:    dump_list(&n->as.object.props, depth + 1); break;
    case NODE_PROPERTY:  dump(n->as.property.value, depth + 1); break;
    case NODE_CALL:
      dump(n->as.call.callee, depth + 1);
      dump_list(&n->as.call.args, depth + 1);
      break;
    case NODE_NEW:
      dump(n->as.new_.callee, depth + 1);
      dump_list(&n->as.new_.args, depth + 1);
      break;
    case NODE_MEMBER:    dump(n->as.member.obj, depth + 1); break;
    case NODE_INDEX:
      dump(n->as.index.obj, depth + 1);
      dump(n->as.index.index, depth + 1);
      break;
    default:
      break;
  }
}

void node_dump(Node *n) {
  dump(n, 0);
}
