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

/* Generic AST traversal. The callback runs on every node before its children
** and returns non-zero to skip that node's subtree. */

typedef int (*AstVisit)(Node *n, void *ud);

static void ast_walk(Node *n, AstVisit cb, void *ud);

static void ast_walk_list(NodeList *l, AstVisit cb, void *ud) {
  int i;
  for (i = 0; i < l->count; i++) { ast_walk(l->items[i], cb, ud); }
}

static void ast_walk(Node *n, AstVisit cb, void *ud) {
  if (!n || cb(n, ud)) { return; }
  switch (n->type) {
    case NODE_PROGRAM:   ast_walk_list(&n->as.program.body, cb, ud); break;
    case NODE_PACKAGE:   ast_walk(n->as.package.body, cb, ud); break;
    case NODE_CLASS:     ast_walk(n->as.class_.body, cb, ud); break;
    case NODE_INTERFACE: ast_walk(n->as.interface_.body, cb, ud); break;
    case NODE_FUNCTION:
      ast_walk_list(&n->as.function.params, cb, ud);
      ast_walk(n->as.function.body, cb, ud);
      break;
    case NODE_VAR:       ast_walk_list(&n->as.var.decls, cb, ud); break;
    case NODE_VARDECL:   ast_walk(n->as.vardecl.init, cb, ud); break;
    case NODE_PARAM:     ast_walk(n->as.param.value, cb, ud); break;
    case NODE_BLOCK:     ast_walk_list(&n->as.block.stmts, cb, ud); break;
    case NODE_EXPRSTMT:  ast_walk(n->as.exprstmt.expr, cb, ud); break;
    case NODE_IF:
      ast_walk(n->as.if_.cond, cb, ud);
      ast_walk(n->as.if_.then_, cb, ud);
      ast_walk(n->as.if_.else_, cb, ud);
      break;
    case NODE_WHILE:
      ast_walk(n->as.while_.cond, cb, ud);
      ast_walk(n->as.while_.body, cb, ud);
      break;
    case NODE_DO:
      ast_walk(n->as.do_.body, cb, ud);
      ast_walk(n->as.do_.cond, cb, ud);
      break;
    case NODE_FOR:
      ast_walk(n->as.for_.init, cb, ud);
      ast_walk(n->as.for_.cond, cb, ud);
      ast_walk(n->as.for_.update, cb, ud);
      ast_walk(n->as.for_.body, cb, ud);
      break;
    case NODE_FORIN:
      ast_walk(n->as.forin.decl, cb, ud);
      ast_walk(n->as.forin.iter, cb, ud);
      ast_walk(n->as.forin.body, cb, ud);
      break;
    case NODE_SWITCH:
      ast_walk(n->as.switch_.disc, cb, ud);
      ast_walk_list(&n->as.switch_.cases, cb, ud);
      break;
    case NODE_CASE:
      ast_walk(n->as.case_.test, cb, ud);
      ast_walk_list(&n->as.case_.body, cb, ud);
      break;
    case NODE_RETURN:    ast_walk(n->as.ret.value, cb, ud); break;
    case NODE_THROW:     ast_walk(n->as.throw_.value, cb, ud); break;
    case NODE_TRY:
      ast_walk(n->as.try_.body, cb, ud);
      ast_walk_list(&n->as.try_.catches, cb, ud);
      ast_walk(n->as.try_.finally_, cb, ud);
      break;
    case NODE_CATCH:     ast_walk(n->as.catch_.body, cb, ud); break;
    case NODE_LABEL:     ast_walk(n->as.label.target, cb, ud); break;
    case NODE_UNARY: case NODE_UPDATE: ast_walk(n->as.unary.operand, cb, ud); break;
    case NODE_BINARY: case NODE_LOGICAL:
      ast_walk(n->as.binary.left, cb, ud);
      ast_walk(n->as.binary.right, cb, ud);
      break;
    case NODE_ASSIGN:
      ast_walk(n->as.assign.target, cb, ud);
      ast_walk(n->as.assign.value, cb, ud);
      break;
    case NODE_COND:
      ast_walk(n->as.cond.cond, cb, ud);
      ast_walk(n->as.cond.then_, cb, ud);
      ast_walk(n->as.cond.else_, cb, ud);
      break;
    case NODE_SEQ:       ast_walk_list(&n->as.seq.items, cb, ud); break;
    case NODE_ARRAY:     ast_walk_list(&n->as.array.items, cb, ud); break;
    case NODE_OBJECT:    ast_walk_list(&n->as.object.props, cb, ud); break;
    case NODE_PROPERTY:  ast_walk(n->as.property.value, cb, ud); break;
    case NODE_CALL:
      ast_walk(n->as.call.callee, cb, ud);
      ast_walk_list(&n->as.call.args, cb, ud);
      break;
    case NODE_NEW:
      ast_walk(n->as.new_.callee, cb, ud);
      ast_walk_list(&n->as.new_.args, cb, ud);
      break;
    case NODE_MEMBER:    ast_walk(n->as.member.obj, cb, ud); break;
    case NODE_INDEX:
      ast_walk(n->as.index.obj, cb, ud);
      ast_walk(n->as.index.index, cb, ud);
      break;
    default:
      break;
  }
}
