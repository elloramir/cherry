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

#include <ctype.h>
#include <setjmp.h>
#include <stdarg.h>
#include <stdio.h>
#include <string.h>

#define PREC_COMMA   1
#define PREC_ASSIGN  2
#define PREC_COND    3
#define PREC_LOR     4
#define PREC_LAND    5
#define PREC_BOR     6
#define PREC_BXOR    7
#define PREC_BAND    8
#define PREC_EQ      9
#define PREC_REL     10
#define PREC_SHIFT   11
#define PREC_ADD     12
#define PREC_MUL     13

typedef struct Parser {
  Arena *arena;
  Lexer lx;
  Token cur;
  Token prev;
  jmp_buf onerror;
  char error[256];
  int line;
  int keep_docs;
  int no_in;
  String ns_attr;
  const char *dir;
} Parser;

void parser_init(Parser *p, Arena *a, const char *src);
void parser_set_dir(Parser *p, const char *path);
Node* parser_parse(Parser *p);
static char* cherry_readfile(const char *path);

static Node* parse_expr(Parser *p, int min_prec);
static Node* parse_unary(Parser *p);
/* int(), uint(), Number(), Boolean() and String() with no argument are the default value of the type. */
static Node* conversion_default(Parser *p, Node *callee, int line) {
  Node *v;
  if (callee->type != NODE_IDENT) { return NULL; }
  if (string_equal_cstr(callee->as.ident.name, "String")) { v = node_new(p->arena, NODE_STRING, line); v->as.string.value = GetStr(""); }
  else if (string_equal_cstr(callee->as.ident.name, "Boolean")) { v = node_new(p->arena, NODE_BOOL, line); v->as.bool_.value = 0; }
  else if (string_equal_cstr(callee->as.ident.name, "Number") || string_equal_cstr(callee->as.ident.name, "int") ||
           string_equal_cstr(callee->as.ident.name, "uint")) { v = node_new(p->arena, NODE_NUMBER, line); v->as.number.value = 0; }
  else { return NULL; }
  return v;
}

static Node* parse_postfix(Parser *p);
static Node* parse_primary(Parser *p);
static Node* parse_statement(Parser *p);
static Node* parse_block(Parser *p);
/* Looks for a `return value;` of this function, not of the functions inside it. */
static int returns_value(Node *n, void *ud) {
  if (n->type == NODE_FUNCTION) { return 1; }
  if (n->type == NODE_RETURN && n->as.ret.value) { *(int*) ud = 1; }
  return 0;
}

static Node* parse_function(Parser *p, int flags, int is_decl);
static Node* parse_for(Parser *p);
static NodeList parse_params(Parser *p);
static Node* parse_class(Parser *p, int flags);
static Node* parse_interface(Parser *p, int flags);
static Node* parse_import(Parser *p);
static int parse_modifiers(Parser *p);
static int is_modifier(TokenType t);
static int at_virtual(Parser *p);
static int at_ns_attr(Parser *p);

static void error(Parser *p, const char *fmt, ...) {
  va_list ap;
  p->line = p->cur.line;
  va_start(ap, fmt);
  vsnprintf(p->error, sizeof(p->error), fmt, ap);
  va_end(ap);
  longjmp(p->onerror, 1);
}

static void parser_next(Parser *p) {
  p->prev = p->cur;
  p->cur = lexer_next(&p->lx);
  if (p->cur.type == TOK_ERROR) { error(p, "unexpected character"); }
}

static int check(Parser *p, TokenType t) {
  return p->cur.type == t;
}

static int match(Parser *p, TokenType t) {
  if (p->cur.type == t) { parser_next(p); return 1; }
  return 0;
}

static void expect(Parser *p, TokenType t, const char *what) {
  if (p->cur.type != t) { error(p, "expected %s", what); }
  parser_next(p);
}

/* A statement ends at ';', or (automatic semicolon insertion) before '}', at the end of the file
** or when the next token starts a new line. */
static void expect_semi(Parser *p) {
  if (match(p, TOK_SEMI)) { return; }
  if (check(p, TOK_RBRACE) || check(p, TOK_EOF) || p->cur.line > p->prev.line) { return; }
  error(p, "expected ';'");
}

static String token_string(Token *t) {
  return string_from_parts(t->start, (size_t) t->length);
}

/* Words that are only keywords in some positions and can name variables elsewhere. */
static int is_soft_keyword(TokenType t) {
  return t == TOK_GET || t == TOK_SET || t == TOK_EACH || t == TOK_INCLUDE || t == TOK_USE ||
         t == TOK_NAMESPACE || t == TOK_DYNAMIC || t == TOK_NATIVE || t == TOK_FINAL;
}

static String expect_ident(Parser *p, const char *what) {
  String s;
  if (p->cur.type != TOK_IDENT && !is_soft_keyword(p->cur.type)) {
    error(p, "expected %s", what);
  }
  s = token_string(&p->cur);
  parser_next(p);
  return s;
}

static int is_assign_op(TokenType t) {
  switch (t) {
    case TOK_ASSIGN: case TOK_ADD_ASSIGN: case TOK_SUB_ASSIGN:
    case TOK_MUL_ASSIGN: case TOK_DIV_ASSIGN: case TOK_MOD_ASSIGN:
    case TOK_SHL_ASSIGN: case TOK_SHR_ASSIGN: case TOK_USHR_ASSIGN:
    case TOK_AND_ASSIGN: case TOK_OR_ASSIGN: case TOK_XOR_ASSIGN: case TOK_LAND_ASSIGN: case TOK_LOR_ASSIGN:
      return 1;
    default:
      return 0;
  }
}

static int binary_prec(TokenType t) {
  switch (t) {
    case TOK_COMMA: return PREC_COMMA;
    case TOK_ASSIGN: case TOK_ADD_ASSIGN: case TOK_SUB_ASSIGN:
    case TOK_MUL_ASSIGN: case TOK_DIV_ASSIGN: case TOK_MOD_ASSIGN:
    case TOK_SHL_ASSIGN: case TOK_SHR_ASSIGN: case TOK_USHR_ASSIGN:
    case TOK_AND_ASSIGN: case TOK_OR_ASSIGN: case TOK_XOR_ASSIGN: case TOK_LAND_ASSIGN: case TOK_LOR_ASSIGN:
      return PREC_ASSIGN;
    case TOK_QUESTION: return PREC_COND;
    case TOK_LOR:  return PREC_LOR;
    case TOK_LAND: return PREC_LAND;
    case TOK_OR:   return PREC_BOR;
    case TOK_XOR:  return PREC_BXOR;
    case TOK_AND:  return PREC_BAND;
    case TOK_EQ: case TOK_NE: case TOK_SEQ: case TOK_SNE:
      return PREC_EQ;
    case TOK_LT: case TOK_GT: case TOK_LE: case TOK_GE:
    case TOK_INSTANCEOF: case TOK_IN: case TOK_IS: case TOK_AS:
      return PREC_REL;
    case TOK_SHL: case TOK_SHR: case TOK_USHR:
      return PREC_SHIFT;
    case TOK_ADD: case TOK_SUB:
      return PREC_ADD;
    case TOK_MUL: case TOK_DIV: case TOK_MOD:
      return PREC_MUL;
    default:
      return 0;
  }
}

static int is_access_keyword(TokenType t) {
  return t == TOK_PUBLIC || t == TOK_PRIVATE || t == TOK_PROTECTED || t == TOK_INTERNAL;
}

/* `first` or `first::name`: a name in a namespace (an interface name works as one too) is one name with the "::" kept in it. */
static String parse_qualified_rest(Parser *p, String first) {
  String second;
  if (!check(p, TOK_DCOLON)) { return first; }
  parser_next(p);
  second = expect_ident(p, "name after '::'");
  return string_concat(string_concat(first, GetStr("::")), second);
}

/* The name written after a '.', with the qualifier of `public::name` and friends dropped. */
static String parse_member_name(Parser *p) {
  if (is_access_keyword(p->cur.type)) {
    Lexer ahead = p->lx;
    if (lexer_next(&ahead).type == TOK_DCOLON) {
      parser_next(p);
      parser_next(p);
      return expect_ident(p, "name after '::'");
    }
  }
  return parse_qualified_rest(p, expect_ident(p, "member name"));
}

static String parse_dotted_name(Parser *p) {
  const char *start = p->cur.start;
  const char *end = p->cur.start + p->cur.length;
  parser_next(p);
  while (check(p, TOK_DOT)) {
    parser_next(p);
    end = p->cur.start + p->cur.length;
    if (check(p, TOK_MUL)) { parser_next(p); break; }
    parser_next(p);
  }
  return string_from_parts(start, (size_t) (end - start));
}

static void parse_generic_args(Parser *p, const char **end) {
  int depth = 0;
  do {
    if (check(p, TOK_LT)) { depth++; }
    else if (check(p, TOK_GT)) { depth--; }
    else if (check(p, TOK_SHR)) { depth -= 2; }
    *end = p->cur.start + p->cur.length;
    parser_next(p);
  } while (depth > 0 && p->cur.type != TOK_EOF);
}

static String parse_type_string(Parser *p) {
  const char *start = p->cur.start;
  const char *end = p->cur.start + p->cur.length;
  if (!(check(p, TOK_IDENT) || check(p, TOK_VOID) || check(p, TOK_MUL))) {
    error(p, "expected type name");
  }
  parser_next(p);
  for (;;) {
    if (check(p, TOK_DOT)) {
      parser_next(p);
      if (check(p, TOK_LT)) {
        parse_generic_args(p, &end);
        break;
      }
      end = p->cur.start + p->cur.length;
      parser_next(p);
    } else if (check(p, TOK_LT)) {
      parse_generic_args(p, &end);
      break;
    } else {
      break;
    }
  }
  return string_from_parts(start, (size_t) (end - start));
}

static Node* parse_type_ref(Parser *p) {
  Node *n = node_new(p->arena, NODE_IDENT, p->cur.line);
  n->as.ident.name = parse_type_string(p);
  return n;
}

static String parse_opt_type(Parser *p) {
  String s = {0, NULL};
  if (match(p, TOK_COLON)) { return parse_type_string(p); }
  return s;
}

static NodeList parse_args(Parser *p) {
  NodeList l = {0};
  expect(p, TOK_LPAREN, "'('");
  while (!check(p, TOK_RPAREN)) {
    nodelist_push(p->arena, &l, parse_expr(p, PREC_ASSIGN));
    if (!match(p, TOK_COMMA)) { break; }
    if (check(p, TOK_RPAREN)) { error(p, "expected an argument after ','"); }
  }
  expect(p, TOK_RPAREN, "')'");
  return l;
}

static int hex_digit(int c) {
  if (c >= '0' && c <= '9') { return c - '0'; }
  if (c >= 'a' && c <= 'f') { return c - 'a' + 10; }
  if (c >= 'A' && c <= 'F') { return c - 'A' + 10; }
  return -1;
}

static int utf8_encode(char *out, unsigned cp) {
  if (cp < 0x80) { out[0] = (char) cp; return 1; }
  if (cp < 0x800) {
    out[0] = (char) (0xC0 | (cp >> 6));
    out[1] = (char) (0x80 | (cp & 0x3F));
    return 2;
  }
  out[0] = (char) (0xE0 | (cp >> 12));
  out[1] = (char) (0x80 | ((cp >> 6) & 0x3F));
  out[2] = (char) (0x80 | (cp & 0x3F));
  return 3;
}

/* Decodes the escape sequences of a string literal body (quotes excluded). */
static String string_unescape(Parser *p, const char *src, int len) {
  char *out = malloc((size_t) len + 1);
  int n = 0, i = 0;
  String s;
  while (i < len) {
    char c = src[i++];
    if (c != '\\' || i >= len) { out[n++] = c; continue; }
    c = src[i++];
    switch (c) {
      case 'n': out[n++] = '\n'; break;
      case 't': out[n++] = '\t'; break;
      case 'r': out[n++] = '\r'; break;
      case 'b': out[n++] = '\b'; break;
      case 'f': out[n++] = '\f'; break;
      case 'v': out[n++] = '\v'; break;
      case '0': out[n++] = '\0'; break;
      case 'x': case 'u': {
        int digits = c == 'x' ? 2 : 4, k;
        unsigned cp = 0;
        for (k = 0; k < digits; k++) {
          int h = i + k < len ? hex_digit((unsigned char) src[i + k]) : -1;
          if (h < 0) { free(out); error(p, "invalid escape sequence"); }
          cp = cp * 16 + (unsigned) h;
        }
        i += digits;
        n += utf8_encode(out + n, cp);
        break;
      }
      case '\n': break;
      default: out[n++] = c; break;
    }
  }
  s = string_from_parts(out, (size_t) n);
  free(out);
  return s;
}

static Node* parse_array(Parser *p) {
  Node *n = node_new(p->arena, NODE_ARRAY, p->cur.line);
  parser_next(p);
  while (!check(p, TOK_RBRACKET)) {
    nodelist_push(p->arena, &n->as.array.items, parse_expr(p, PREC_ASSIGN));
    if (!match(p, TOK_COMMA)) { break; }
  }
  expect(p, TOK_RBRACKET, "']'");
  return n;
}

static Node* parse_object(Parser *p) {
  Node *n = node_new(p->arena, NODE_OBJECT, p->cur.line);
  parser_next(p);
  while (!check(p, TOK_RBRACE)) {
    Node *pr = node_new(p->arena, NODE_PROPERTY, p->cur.line);
    if (check(p, TOK_STRING)) {
      pr->as.property.key = string_unescape(p, p->cur.start + 1, p->cur.length - 2);
      parser_next(p);
    } else if (check(p, TOK_NUMBER)) {
      pr->as.property.key = token_string(&p->cur);
      parser_next(p);
    } else {
      pr->as.property.key = expect_ident(p, "property name");
    }
    expect(p, TOK_COLON, "':'");
    pr->as.property.value = parse_expr(p, PREC_ASSIGN);
    nodelist_push(p->arena, &n->as.object.props, pr);
    if (!match(p, TOK_COMMA)) { break; }
  }
  expect(p, TOK_RBRACE, "'}'");
  return n;
}

static Node* parse_new(Parser *p) {
  Node *n = node_new(p->arena, NODE_NEW, p->cur.line);
  Node *callee = node_new(p->arena, NODE_IDENT, p->cur.line);
  parser_next(p);
  if (check(p, TOK_LT)) {
    /* new <T>[a, b, c]: a Vector literal. */
    const char *start = p->cur.start;
    const char *end;
    Node *lit = node_new(p->arena, NODE_ARRAY, n->line);
    String targ;
    parse_generic_args(p, &end);
    targ = string_from_parts(start, (size_t) (end - start));
    lit->as.array.vtype = string_concat(GetStr("Vector."), targ);
    if (!check(p, TOK_LBRACKET)) { error(p, "expected '[' after vector type"); }
    parser_next(p);
    while (!check(p, TOK_RBRACKET)) {
      nodelist_push(p->arena, &lit->as.array.items, parse_expr(p, PREC_ASSIGN));
      if (!match(p, TOK_COMMA)) { break; }
    }
    expect(p, TOK_RBRACKET, "']'");
    return lit;
  }
  callee->as.ident.name = parse_type_string(p);
  n->as.new_.callee = callee;
  if (check(p, TOK_LPAREN)) { n->as.new_.args = parse_args(p); }
  if (string_equal_cstr(callee->as.ident.name, "String") || string_equal_cstr(callee->as.ident.name, "Number") ||
      string_equal_cstr(callee->as.ident.name, "Boolean") || string_equal_cstr(callee->as.ident.name, "int") ||
      string_equal_cstr(callee->as.ident.name, "uint")) {
    /* new String(x), new Number(x), new Boolean(x), new int(x) are the values themselves (there are no wrapper objects). */
    if (n->as.new_.args.count == 0) { return conversion_default(p, callee, n->line); }
    Node *call = node_new(p->arena, NODE_CALL, n->line);
    call->as.call.callee = callee;
    call->as.call.args = n->as.new_.args;
    return call;
  }
  if (string_equal_cstr(callee->as.ident.name, "Function") && n->as.new_.args.count == 0) {
    /* new Function() is a function that does nothing. */
    Node *fn = node_new(p->arena, NODE_FUNCTION, n->line);
    fn->as.function.body = node_new(p->arena, NODE_BLOCK, n->line);
    return fn;
  }
  return n;
}

/* /body/flags: rescanned from the '/' token, then built as new RegExp("body", "flags"). */
static Node* parse_regex(Parser *p) {
  Token tok = p->cur;
  const char *q = tok.start + 1;
  const char *body = q;
  const char *flags;
  int in_class = 0;
  Node *n = node_new(p->arena, NODE_NEW, tok.line);
  Node *callee = node_new(p->arena, NODE_IDENT, tok.line);
  Node *src = node_new(p->arena, NODE_STRING, tok.line);
  Node *fl = node_new(p->arena, NODE_STRING, tok.line);
  while (*q && *q != '\n') {
    if (*q == '\\' && q[1]) { q += 2; continue; }
    if (*q == '[') { in_class = 1; }
    else if (*q == ']') { in_class = 0; }
    else if (*q == '/' && !in_class) { break; }
    q++;
  }
  if (*q != '/') { error(p, "unterminated regular expression literal"); }
  src->as.string.value = string_from_parts(body, (size_t) (q - body));
  q++;
  flags = q;
  while (isalpha((unsigned char) *q)) { q++; }
  fl->as.string.value = string_from_parts(flags, (size_t) (q - flags));
  p->lx.p = q;
  parser_next(p);
  callee->as.ident.name = string_from_cstr("RegExp");
  n->as.new_.callee = callee;
  nodelist_push(p->arena, &n->as.new_.args, src);
  nodelist_push(p->arena, &n->as.new_.args, fl);
  return n;
}

static Node* parse_primary(Parser *p) {
  Token tok = p->cur;
  Node *n;
  switch (tok.type) {
    case TOK_DIV: case TOK_DIV_ASSIGN:
      return parse_regex(p);
    case TOK_NUMBER:
      n = node_new(p->arena, NODE_NUMBER, tok.line);
      n->as.number.value = tok.number;
      parser_next(p);
      return n;
    case TOK_STRING:
      n = node_new(p->arena, NODE_STRING, tok.line);
      n->as.string.value = string_unescape(p, tok.start + 1, tok.length - 2);
      parser_next(p);
      return n;
    case TOK_TRUE: case TOK_FALSE:
      n = node_new(p->arena, NODE_BOOL, tok.line);
      n->as.bool_.value = (tok.type == TOK_TRUE);
      parser_next(p);
      return n;
    case TOK_NULL:
      n = node_new(p->arena, NODE_NULL, tok.line);
      parser_next(p);
      return n;
    case TOK_IDENT:
    case TOK_GET:
    case TOK_SET:
    case TOK_EACH:
    case TOK_INCLUDE:
    case TOK_USE:
    case TOK_NAMESPACE:
      n = node_new(p->arena, NODE_IDENT, tok.line);
      n->as.ident.name = token_string(&tok);
      parser_next(p);
      n->as.ident.name = parse_qualified_rest(p, n->as.ident.name);
      return n;
    case TOK_PUBLIC: case TOK_PRIVATE: case TOK_PROTECTED: case TOK_INTERNAL: {
      /* public::name is the plain name */
      Lexer ahead = p->lx;
      if (lexer_next(&ahead).type != TOK_DCOLON) { error(p, "unexpected token in expression"); }
      parser_next(p);
      parser_next(p);
      n = node_new(p->arena, NODE_IDENT, tok.line);
      n->as.ident.name = expect_ident(p, "name after '::'");
      return n;
    }
    case TOK_THIS:
      n = node_new(p->arena, NODE_THIS, tok.line);
      parser_next(p);
      return n;
    case TOK_SUPER:
      n = node_new(p->arena, NODE_SUPER, tok.line);
      parser_next(p);
      return n;
    case TOK_LPAREN:
      parser_next(p);
      n = parse_expr(p, PREC_COMMA);
      expect(p, TOK_RPAREN, "')'");
      return n;
    case TOK_LBRACKET:
      return parse_array(p);
    case TOK_LBRACE:
      return parse_object(p);
    case TOK_FUNCTION:
      return parse_function(p, 0, 0);
    case TOK_NEW:
      return parse_new(p);
    default:
      error(p, "unexpected token in expression");
  }
  return NULL;
}

static Node* parse_postfix(Parser *p) {
  Node *e = parse_primary(p);
  for (;;) {
    switch (p->cur.type) {
      case TOK_DOT: {
        Node *n;
        parser_next(p);
        n = node_new(p->arena, NODE_MEMBER, e->line);
        n->as.member.obj = e;
        n->as.member.name = parse_member_name(p);
        if (e->type == NODE_IDENT && (string_equal_cstr(e->as.ident.name, "int") || string_equal_cstr(e->as.ident.name, "uint")) &&
            (string_equal_cstr(n->as.member.name, "MAX_VALUE") || string_equal_cstr(n->as.member.name, "MIN_VALUE"))) {
          /* int.MAX_VALUE and friends are constants of the types int and uint */
          int is_int = string_equal_cstr(e->as.ident.name, "int");
          int is_max = string_equal_cstr(n->as.member.name, "MAX_VALUE");
          n = node_new(p->arena, NODE_NUMBER, e->line);
          n->as.number.value = is_int ? (is_max ? 2147483647.0 : -2147483648.0) : (is_max ? 4294967295.0 : 0.0);
        }
        e = n;
        break;
      }
      case TOK_LBRACKET: {
        Node *n = node_new(p->arena, NODE_INDEX, e->line);
        parser_next(p);
        n->as.index.obj = e;
        n->as.index.index = parse_expr(p, PREC_COMMA);
        expect(p, TOK_RBRACKET, "']'");
        e = n;
        break;
      }
      case TOK_LPAREN: {
        Node *n = node_new(p->arena, NODE_CALL, e->line);
        Node *dv;
        n->as.call.callee = e;
        n->as.call.args = parse_args(p);
        dv = n->as.call.args.count == 0 ? conversion_default(p, e, e->line) : NULL;
        e = dv ? dv : n;
        break;
      }
      case TOK_INC: case TOK_DEC: {
        Node *n = node_new(p->arena, NODE_UPDATE, e->line);
        n->as.unary.op = p->cur.type;
        n->as.unary.prefix = 0;
        n->as.unary.operand = e;
        parser_next(p);
        e = n;
        break;
      }
      default:
        return e;
    }
  }
}

static Node* parse_unary(Parser *p) {
  TokenType t = p->cur.type;
  if (t == TOK_NOT || t == TOK_BNOT || t == TOK_ADD || t == TOK_SUB ||
      t == TOK_TYPEOF || t == TOK_DELETE || t == TOK_VOID) {
    Node *n = node_new(p->arena, NODE_UNARY, p->cur.line);
    n->as.unary.op = t;
    n->as.unary.prefix = 1;
    parser_next(p);
    n->as.unary.operand = parse_unary(p);
    return n;
  }
  if (t == TOK_INC || t == TOK_DEC) {
    Node *n = node_new(p->arena, NODE_UPDATE, p->cur.line);
    n->as.unary.op = t;
    n->as.unary.prefix = 1;
    parser_next(p);
    n->as.unary.operand = parse_unary(p);
    return n;
  }
  return parse_postfix(p);
}

static Node* parse_expr(Parser *p, int min_prec) {
  Node *lhs = parse_unary(p);
  for (;;) {
    TokenType op = p->cur.type;
    int prec = binary_prec(op);
    if (prec == 0 || prec < min_prec) { break; }
    if (op == TOK_IN && p->no_in) { break; }

    if (op == TOK_QUESTION) {
      Node *n;
      parser_next(p);
      n = node_new(p->arena, NODE_COND, lhs->line);
      n->as.cond.cond = lhs;
      n->as.cond.then_ = parse_expr(p, PREC_ASSIGN);
      expect(p, TOK_COLON, "':'");
      n->as.cond.else_ = parse_expr(p, PREC_COND);
      lhs = n;
      continue;
    }

    parser_next(p);
    {
      int next = is_assign_op(op) ? prec : prec + 1;
      Node *rhs = (op == TOK_IS || op == TOK_AS || op == TOK_INSTANCEOF) && 
        (check(p, TOK_IDENT) || check(p, TOK_MUL) || check(p, TOK_VOID))
        ? parse_type_ref(p) : parse_expr(p, next);
      Node *n;
      if (op == TOK_LAND_ASSIGN || op == TOK_LOR_ASSIGN) {
        Node *both = node_new(p->arena, NODE_LOGICAL, lhs->line);
        both->as.binary.op = op == TOK_LAND_ASSIGN ? TOK_LAND : TOK_LOR;
        both->as.binary.left = lhs;
        both->as.binary.right = rhs;
        n = node_new(p->arena, NODE_ASSIGN, lhs->line);
        n->as.assign.op = TOK_ASSIGN;
        n->as.assign.target = lhs;
        n->as.assign.value = both;
      } else if (is_assign_op(op)) {
        n = node_new(p->arena, NODE_ASSIGN, lhs->line);
        n->as.assign.op = op;
        n->as.assign.target = lhs;
        n->as.assign.value = rhs;
      } else if (op == TOK_LAND || op == TOK_LOR) {
        n = node_new(p->arena, NODE_LOGICAL, lhs->line);
        n->as.binary.op = op;
        n->as.binary.left = lhs;
        n->as.binary.right = rhs;
      } else if (op == TOK_COMMA) {
        n = node_new(p->arena, NODE_SEQ, lhs->line);
        if (lhs->type == NODE_SEQ) { n->as.seq.items = lhs->as.seq.items; }
        else { nodelist_push(p->arena, &n->as.seq.items, lhs); }
        nodelist_push(p->arena, &n->as.seq.items, rhs);
      } else {
        n = node_new(p->arena, NODE_BINARY, lhs->line);
        n->as.binary.op = op;
        n->as.binary.left = lhs;
        n->as.binary.right = rhs;
      }
      lhs = n;
    }
  }
  return lhs;
}

static Node* parse_exprstmt(Parser *p) {
  Node *n = node_new(p->arena, NODE_EXPRSTMT, p->cur.line);
  n->as.exprstmt.expr = parse_expr(p, PREC_COMMA);
  expect_semi(p);
  return n;
}

static Node* parse_if(Parser *p) {
  Node *n = node_new(p->arena, NODE_IF, p->cur.line);
  parser_next(p);
  expect(p, TOK_LPAREN, "'('");
  n->as.if_.cond = parse_expr(p, PREC_COMMA);
  expect(p, TOK_RPAREN, "')'");
  n->as.if_.then_ = parse_statement(p);
  if (match(p, TOK_ELSE)) { n->as.if_.else_ = parse_statement(p); }
  return n;
}

static Node* parse_while(Parser *p) {
  Node *n = node_new(p->arena, NODE_WHILE, p->cur.line);
  parser_next(p);
  expect(p, TOK_LPAREN, "'('");
  n->as.while_.cond = parse_expr(p, PREC_COMMA);
  expect(p, TOK_RPAREN, "')'");
  n->as.while_.body = parse_statement(p);
  return n;
}

static Node* parse_do(Parser *p) {
  Node *n = node_new(p->arena, NODE_DO, p->cur.line);
  parser_next(p);
  n->as.do_.body = parse_statement(p);
  expect(p, TOK_WHILE, "'while'");
  expect(p, TOK_LPAREN, "'('");
  n->as.do_.cond = parse_expr(p, PREC_COMMA);
  expect(p, TOK_RPAREN, "')'");
  expect_semi(p);
  return n;
}

static Node* parse_jump(Parser *p, NodeType type) {
  Node *n = node_new(p->arena, type, p->cur.line);
  parser_next(p);
  if (check(p, TOK_IDENT)) {
    n->as.jump.label = token_string(&p->cur);
    parser_next(p);
  }
  expect_semi(p);
  return n;
}

static Node* parse_return(Parser *p) {
  Node *n = node_new(p->arena, NODE_RETURN, p->cur.line);
  parser_next(p);
  if (!check(p, TOK_SEMI) && !check(p, TOK_RBRACE) && p->cur.line == n->line) { n->as.ret.value = parse_expr(p, PREC_COMMA); }
  expect_semi(p);
  return n;
}

static Node* parse_throw(Parser *p) {
  Node *n = node_new(p->arena, NODE_THROW, p->cur.line);
  parser_next(p);
  n->as.throw_.value = parse_expr(p, PREC_COMMA);
  expect_semi(p);
  return n;
}

static Node* parse_try(Parser *p) {
  Node *n = node_new(p->arena, NODE_TRY, p->cur.line);
  parser_next(p);
  n->as.try_.body = parse_block(p);
  while (check(p, TOK_CATCH)) {
    Node *c = node_new(p->arena, NODE_CATCH, p->cur.line);
    parser_next(p);
    expect(p, TOK_LPAREN, "'('");
    c->as.catch_.name = expect_ident(p, "catch parameter");
    c->as.catch_.type = parse_opt_type(p);
    expect(p, TOK_RPAREN, "')'");
    c->as.catch_.body = parse_block(p);
    nodelist_push(p->arena, &n->as.try_.catches, c);
  }
  if (match(p, TOK_FINALLY)) { n->as.try_.finally_ = parse_block(p); }
  if (n->as.try_.catches.count == 0 && !n->as.try_.finally_) { error(p, "a try needs a catch or a finally"); }
  return n;
}

static Node* parse_switch(Parser *p) {
  Node *n = node_new(p->arena, NODE_SWITCH, p->cur.line);
  parser_next(p);
  expect(p, TOK_LPAREN, "'('");
  n->as.switch_.disc = parse_expr(p, PREC_COMMA);
  expect(p, TOK_RPAREN, "')'");
  expect(p, TOK_LBRACE, "'{'");
  while (!check(p, TOK_RBRACE) && p->cur.type != TOK_EOF) {
    Node *c = node_new(p->arena, NODE_CASE, p->cur.line);
    if (match(p, TOK_CASE)) {
      c->as.case_.test = parse_expr(p, PREC_COMMA);
      expect(p, TOK_COLON, "':'");
    } else if (match(p, TOK_DEFAULT)) {
      expect(p, TOK_COLON, "':'");
    } else {
      error(p, "expected 'case' or 'default'");
    }
    while (!check(p, TOK_CASE) && !check(p, TOK_DEFAULT) &&
           !check(p, TOK_RBRACE) && p->cur.type != TOK_EOF) {
      nodelist_push(p->arena, &c->as.case_.body, parse_statement(p));
    }
    nodelist_push(p->arena, &n->as.switch_.cases, c);
  }
  expect(p, TOK_RBRACE, "'}'");
  return n;
}

static Node* parse_var_decls(Parser *p, int flags) {
  Node *n = node_new(p->arena, NODE_VAR, p->cur.line);
  n->as.var.flags = flags;
  if (check(p, TOK_CONST)) { n->as.var.flags |= MOD_CONST; }
  parser_next(p);
  do {
    Node *d = node_new(p->arena, NODE_VARDECL, p->cur.line);
    d->as.vardecl.name = expect_ident(p, "variable name");
    if (p->ns_attr.size) { d->as.vardecl.name = string_concat(string_concat(p->ns_attr, GetStr("::")), d->as.vardecl.name); }
    d->as.vardecl.type = parse_opt_type(p);
    if (match(p, TOK_ASSIGN)) { d->as.vardecl.init = parse_expr(p, PREC_ASSIGN); }
    nodelist_push(p->arena, &n->as.var.decls, d);
  } while (match(p, TOK_COMMA));
  p->ns_attr.size = 0;
  return n;
}

static Node* parse_var(Parser *p, int flags) {
  Node *n = parse_var_decls(p, flags);
  expect_semi(p);
  return n;
}

/* `namespace x = "uri";`: namespaces are names; the declaration itself has no effect. */
static Node* parse_namespace(Parser *p) {
  Node *n = node_new(p->arena, NODE_NAMESPACE, p->cur.line);
  parser_next(p);
  n->as.import.name = expect_ident(p, "namespace name");
  while (!check(p, TOK_SEMI) && !check(p, TOK_RBRACE) && !check(p, TOK_EOF) && p->cur.line == n->line) { parser_next(p); }
  match(p, TOK_SEMI);
  return n;
}

static Node* parse_declaration(Parser *p) {
  int flags = parse_modifiers(p);
  switch (p->cur.type) {
    case TOK_CLASS:     return parse_class(p, flags);
    case TOK_INTERFACE: return parse_interface(p, flags);
    case TOK_FUNCTION:  return parse_function(p, flags, 1);
    case TOK_VAR:
    case TOK_CONST:     return parse_var(p, flags);
    case TOK_NAMESPACE: return parse_namespace(p);
    default:            error(p, "expected declaration");
  }
  return NULL;
}

static Node* parse_statement_inner(Parser *p);

static void attach_doc(Parser *p, Node *n, const char *doc, int length) {
  char *copy;
  if (!p->keep_docs || !doc || !n || n->doc) { return; }
  copy = arena_alloc(p->arena, (size_t) length + 1, 1);
  if (!copy) { return; }
  memcpy(copy, doc, (size_t) length);
  copy[length] = '\0';
  n->doc = copy;
  n->doc_length = length;
}

/* Declarations carry the comment written right above them (the doc text). */
static int is_documentable(NodeType t) {
  return t == NODE_CLASS || t == NODE_INTERFACE || t == NODE_FUNCTION ||
         t == NODE_VAR || t == NODE_PACKAGE;
}

/* [Embed(...)] style metadata before a declaration: skipped. True when the '[' at the
** current token starts metadata rather than an array literal. */
static int at_metadata(Parser *p) {
  Lexer ahead;
  Token t;
  int depth = 0;
  if (!check(p, TOK_LBRACKET)) { return 0; }
  ahead = p->lx;
  /* p->cur is '[': scan to the matching ']' */
  depth = 1;
  for (;;) {
    t = lexer_next(&ahead);
    if (t.type == TOK_EOF || t.type == TOK_ERROR) { return 0; }
    if (t.type == TOK_LBRACKET) { depth++; }
    else if (t.type == TOK_RBRACKET) { if (--depth == 0) { break; } }
  }
  t = lexer_next(&ahead);
  switch (t.type) {
    case TOK_PUBLIC: case TOK_PRIVATE: case TOK_PROTECTED: case TOK_INTERNAL: case TOK_STATIC:
    case TOK_FINAL: case TOK_OVERRIDE: case TOK_NATIVE: case TOK_DYNAMIC: case TOK_CLASS:
    case TOK_INTERFACE: case TOK_FUNCTION: case TOK_VAR: case TOK_CONST: case TOK_LBRACKET:
      return 1;
    default:
      return 0;
  }
}

static void skip_metadata(Parser *p) {
  int depth = 0;
  do {
    if (check(p, TOK_LBRACKET)) { depth++; }
    else if (check(p, TOK_RBRACKET)) { depth--; }
    else if (check(p, TOK_EOF)) { error(p, "unterminated metadata tag"); }
    parser_next(p);
  } while (depth > 0);
}

static Node* parse_statement(Parser *p) {
  const char *doc = p->cur.doc;
  int doc_length = p->cur.doc_length;
  Node *n = parse_statement_inner(p);
  if (n && is_documentable(n->type)) { attach_doc(p, n, doc, doc_length); }
  return n;
}

/* include "file": the statements of the file stand where the directive is; the path is relative to the file that includes it. */
static Node* parse_include(Parser *p) {
  Node *n = node_new(p->arena, NODE_BLOCK, p->cur.line);
  Lexer saved_lx;
  Token saved_cur, saved_prev;
  String name;
  char *full, *src, *text;
  size_t dl = p->dir ? strlen(p->dir) : 0;
  parser_next(p);
  name = string_unescape(p, p->cur.start + 1, p->cur.length - 2);
  parser_next(p);
  match(p, TOK_SEMI);
  full = arena_alloc(p->arena, dl + name.size + 1, 1);
  if (name.size && name.c_str[0] != '/') { memcpy(full, p->dir, dl); } else { dl = 0; }
  memcpy(full + dl, name.c_str, name.size);
  full[dl + name.size] = '\0';
  src = cherry_readfile(full);
  if (!src) { error(p, "could not open the included file '%s'", full); }
  text = arena_alloc(p->arena, strlen(src) + 1, 1);
  strcpy(text, src);
  free(src);
  saved_lx = p->lx;
  saved_cur = p->cur;
  saved_prev = p->prev;
  lexer_init(&p->lx, text);
  parser_next(p);
  while (p->cur.type != TOK_EOF) { nodelist_push(p->arena, &n->as.block.stmts, parse_statement(p)); }
  p->lx = saved_lx;
  p->cur = saved_cur;
  p->prev = saved_prev;
  return n;
}

static Node* parse_statement_inner(Parser *p) {
  while (at_metadata(p)) { skip_metadata(p); }
  if (p->cur.type == TOK_INCLUDE) {
    Lexer ahead = p->lx;
    Token nx = lexer_next(&ahead);
    if (nx.type == TOK_STRING && nx.line == p->cur.line) { return parse_include(p); }
  }
  if (is_modifier(p->cur.type) || at_virtual(p) || at_ns_attr(p)) { return parse_declaration(p); }
  switch (p->cur.type) {
    case TOK_LBRACE:   return parse_block(p);
    case TOK_IMPORT:   return parse_import(p);
    case TOK_CLASS:    return parse_class(p, 0);
    case TOK_INTERFACE:return parse_interface(p, 0);
    case TOK_VAR:
    case TOK_CONST:    return parse_var(p, 0);
    case TOK_IF:       return parse_if(p);
    case TOK_WHILE:    return parse_while(p);
    case TOK_DO:       return parse_do(p);
    case TOK_FOR:      return parse_for(p);
    case TOK_SWITCH:   return parse_switch(p);
    case TOK_RETURN:   return parse_return(p);
    case TOK_THROW:    return parse_throw(p);
    case TOK_TRY:      return parse_try(p);
    case TOK_BREAK:    return parse_jump(p, NODE_BREAK);
    case TOK_CONTINUE: return parse_jump(p, NODE_CONTINUE);
    case TOK_FUNCTION: return parse_function(p, 0, 1);
    case TOK_NAMESPACE: return parse_namespace(p);
    case TOK_USE: {
      /* use namespace a, b; */
      Node *n = node_new(p->arena, NODE_USENS, p->cur.line);
      parser_next(p);
      if (check(p, TOK_NAMESPACE)) { parser_next(p); }
      n->as.import.name = parse_dotted_name(p);
      while (match(p, TOK_COMMA)) {
        n->as.import.name = string_concat(string_concat(n->as.import.name, GetStr(",")), parse_dotted_name(p));
      }
      expect_semi(p);
      return n;
    }
    case TOK_SEMI: {
      Node *n = node_new(p->arena, NODE_BLOCK, p->cur.line);
      parser_next(p);
      return n;
    }
    case TOK_IDENT: {
      Lexer ahead = p->lx;
      if (lexer_next(&ahead).type == TOK_COLON) {
        Node *n = node_new(p->arena, NODE_LABEL, p->cur.line);
        n->as.label.name = token_string(&p->cur);
        parser_next(p);
        parser_next(p);
        n->as.label.target = parse_statement(p);
        return n;
      }
      return parse_exprstmt(p);
    }
    default:
      return parse_exprstmt(p);
  }
}

static Node* parse_for(Parser *p) {
  Node *n = node_new(p->arena, NODE_FOR, p->cur.line);
  int each = 0;
  parser_next(p);
  if (match(p, TOK_EACH)) { each = 1; }
  expect(p, TOK_LPAREN, "'('");

  if (check(p, TOK_SEMI)) {
    parser_next(p);
  } else if (check(p, TOK_VAR) || check(p, TOK_CONST)) {
    Node *v = parse_var_decls(p, 0);
    if (check(p, TOK_IN)) {
      parser_next(p);
      n->type = NODE_FORIN;
      n->as.forin.decl = v;
      n->as.forin.iter = parse_expr(p, PREC_COMMA);
      n->as.forin.each = each;
      expect(p, TOK_RPAREN, "')'");
      n->as.forin.body = parse_statement(p);
      return n;
    }
    n->as.for_.init = v;
    expect(p, TOK_SEMI, "';'");
  } else {
    Node *e;
    p->no_in = 1;
    e = parse_expr(p, PREC_COMMA);
    p->no_in = 0;
    if (check(p, TOK_IN)) {
      /* for (target in x) body  is  for (var key:* in x) { target = key; body } */
      Node *v = node_new(p->arena, NODE_VAR, n->line);
      Node *d = node_new(p->arena, NODE_VARDECL, n->line);
      Node *key = node_new(p->arena, NODE_IDENT, n->line);
      Node *set = node_new(p->arena, NODE_ASSIGN, n->line);
      Node *stmt = node_new(p->arena, NODE_EXPRSTMT, n->line);
      Node *body = node_new(p->arena, NODE_BLOCK, n->line);
      parser_next(p);
      d->as.vardecl.name = GetStr("__key");
      d->as.vardecl.type = GetStr("*");
      nodelist_push(p->arena, &v->as.var.decls, d);
      key->as.ident.name = d->as.vardecl.name;
      set->as.assign.op = TOK_ASSIGN;
      set->as.assign.target = e;
      set->as.assign.value = key;
      stmt->as.exprstmt.expr = set;
      nodelist_push(p->arena, &body->as.block.stmts, stmt);
      n->type = NODE_FORIN;
      n->as.forin.decl = v;
      n->as.forin.iter = parse_expr(p, PREC_COMMA);
      n->as.forin.each = each;
      expect(p, TOK_RPAREN, "')'");
      nodelist_push(p->arena, &body->as.block.stmts, parse_statement(p));
      n->as.forin.body = body;
      return n;
    }
    n->as.for_.init = e;
    expect(p, TOK_SEMI, "';'");
  }

  n->as.for_.cond = check(p, TOK_SEMI) ? NULL : parse_expr(p, PREC_COMMA);
  expect(p, TOK_SEMI, "';'");
  n->as.for_.update = check(p, TOK_RPAREN) ? NULL : parse_expr(p, PREC_COMMA);
  expect(p, TOK_RPAREN, "')'");
  n->as.for_.body = parse_statement(p);
  return n;
}

static NodeList parse_params(Parser *p) {
  NodeList l = {0};
  expect(p, TOK_LPAREN, "'('");
  while (!check(p, TOK_RPAREN)) {
    Node *param = node_new(p->arena, NODE_PARAM, p->cur.line);
    if (check(p, TOK_ELLIPSIS)) { param->as.param.rest = 1; parser_next(p); }
    param->as.param.name = expect_ident(p, "parameter name");
    param->as.param.type = parse_opt_type(p);
    if (match(p, TOK_ASSIGN)) { param->as.param.value = parse_expr(p, PREC_ASSIGN); }
    nodelist_push(p->arena, &l, param);
    if (!match(p, TOK_COMMA)) { break; }
    if (param->as.param.rest) { error(p, "the rest parameter must be the last one"); }
    if (check(p, TOK_RPAREN)) { error(p, "expected a parameter after ','"); }
  }
  expect(p, TOK_RPAREN, "')'");
  return l;
}

static int uses_arguments(Node *n, void *ud) {
  if (n->type == NODE_FUNCTION) { return 1; }
  if (n->type == NODE_IDENT && string_equal_cstr(n->as.ident.name, "arguments")) { *(int*) ud = 1; }
  return 0;
}

static Node* parse_function(Parser *p, int flags, int is_decl) {
  Node *n = node_new(p->arena, NODE_FUNCTION, p->cur.line);
  n->as.function.flags = flags;
  parser_next(p);
  if (check(p, TOK_GET) || check(p, TOK_SET)) {
    Token kw = p->cur;
    parser_next(p);
    if (check(p, TOK_LPAREN)) {
      n->as.function.name = token_string(&kw);
    } else {
      if (kw.type == TOK_GET) { n->as.function.flags |= MOD_GET; }
      else { n->as.function.flags |= MOD_SET; }
    }
  }
  if (n->as.function.name.size == 0) {
    if (check(p, TOK_IDENT) || is_soft_keyword(p->cur.type)) {
      n->as.function.name = token_string(&p->cur);
      parser_next(p);
      n->as.function.name = parse_qualified_rest(p, n->as.function.name);
    } else if (is_decl) {
      error(p, "expected function name");
    }
  }
  if (p->ns_attr.size && n->as.function.name.size) {
    n->as.function.name = string_concat(string_concat(p->ns_attr, GetStr("::")), n->as.function.name);
  }
  p->ns_attr.size = 0;
  n->as.function.params = parse_params(p);
  n->as.function.rettype = parse_opt_type(p);
  if (check(p, TOK_LBRACE)) { n->as.function.body = parse_block(p); }
  else { expect_semi(p); }
  /* a function with no return type that returns a value returns an untyped one */
  if (!n->as.function.rettype.size && n->as.function.body && !(n->as.function.flags & (MOD_GET | MOD_SET))) {
    int value = 0;
    ast_walk(n->as.function.body, returns_value, &value);
    if (value) { n->as.function.rettype = string_from_cstr("*"); }
  }
  /* A parameterless function that reads `arguments` receives all its arguments as a rest array. */
  if (n->as.function.body && n->as.function.params.count == 0) {
    int uses = 0;
    ast_walk(n->as.function.body, uses_arguments, &uses);
    if (uses) {
      Node *rest = node_new(p->arena, NODE_PARAM, n->line);
      rest->as.param.name = string_from_cstr("arguments");
      rest->as.param.rest = 1;
      nodelist_push(p->arena, &n->as.function.params, rest);
    }
  }
  return n;
}

static Node* parse_block(Parser *p) {
  Node *n = node_new(p->arena, NODE_BLOCK, p->cur.line);
  expect(p, TOK_LBRACE, "'{'");
  while (!check(p, TOK_RBRACE) && p->cur.type != TOK_EOF) {
    nodelist_push(p->arena, &n->as.block.stmts, parse_statement(p));
  }
  expect(p, TOK_RBRACE, "'}'");
  return n;
}

static int is_modifier(TokenType t) {
  switch (t) {
    case TOK_PUBLIC: case TOK_PRIVATE: case TOK_PROTECTED:
    case TOK_INTERNAL: case TOK_STATIC: case TOK_FINAL:
    case TOK_OVERRIDE: case TOK_DYNAMIC: case TOK_NATIVE:
      return 1;
    default:
      return 0;
  }
}

/* `virtual` is not reserved: it is a modifier (without an effect, every method can be overridden) only before a definition. */
static int at_virtual(Parser *p) {
  Lexer ahead;
  TokenType next;
  String s;
  if (p->cur.type != TOK_IDENT) { return 0; }
  s = token_string(&p->cur);
  if (!string_equal_cstr(s, "virtual")) { return 0; }
  ahead = p->lx;
  next = lexer_next(&ahead).type;
  return next == TOK_FUNCTION || next == TOK_VAR || next == TOK_CONST || is_modifier(next);
}

/* A namespace name before a definition on the same line (`Football function play()`) puts the member in that namespace. */
static int at_ns_attr(Parser *p) {
  Lexer ahead;
  Token next;
  if ((p->cur.type != TOK_IDENT && p->cur.type != TOK_GET && p->cur.type != TOK_SET) || at_virtual(p)) { return 0; }
  ahead = p->lx;
  next = lexer_next(&ahead);
  if (p->cur.type != TOK_IDENT && next.type != TOK_FUNCTION) { return 0; }
  return next.line == p->cur.line && (next.type == TOK_FUNCTION || next.type == TOK_VAR || next.type == TOK_CONST || is_modifier(next.type));
}

static int parse_modifiers(Parser *p) {
  int flags = 0;
  for (;;) {
    if (at_virtual(p)) { parser_next(p); continue; }
    if (at_ns_attr(p)) {
      p->ns_attr = token_string(&p->cur);
      parser_next(p);
      continue;
    }
    switch (p->cur.type) {
      case TOK_PUBLIC:    flags |= MOD_PUBLIC; break;
      case TOK_PRIVATE:   flags |= MOD_PRIVATE; break;
      case TOK_PROTECTED: flags |= MOD_PROTECTED; break;
      case TOK_INTERNAL:  flags |= MOD_INTERNAL; break;
      case TOK_STATIC:    flags |= MOD_STATIC; break;
      case TOK_FINAL:     flags |= MOD_FINAL; break;
      case TOK_OVERRIDE:  flags |= MOD_OVERRIDE; break;
      case TOK_DYNAMIC:   flags |= MOD_DYNAMIC; break;
      case TOK_NATIVE:    flags |= MOD_NATIVE; break;
      default: return flags;
    }
    parser_next(p);
  }
}

/* A class without an explicit constructor gets an empty public one. */
static void add_default_constructor(Parser *p, Node *cls) {
  NodeList *stmts = &cls->as.class_.body->as.block.stmts;
  Node *ctor;
  int i;
  for (i = 0; i < stmts->count; i++) {
    Node *m = stmts->items[i];
    if (m->type == NODE_FUNCTION && string_equal(m->as.function.name, cls->as.class_.name)) { return; }
  }
  ctor = node_new(p->arena, NODE_FUNCTION, cls->line);
  ctor->as.function.flags = MOD_PUBLIC;
  ctor->as.function.name = cls->as.class_.name;
  ctor->as.function.body = node_new(p->arena, NODE_BLOCK, cls->line);
  nodelist_push(p->arena, stmts, ctor);
}

static Node* parse_class(Parser *p, int flags) {
  Node *n = node_new(p->arena, NODE_CLASS, p->cur.line);
  n->as.class_.flags = flags;
  parser_next(p);
  n->as.class_.name = expect_ident(p, "class name");
  if (match(p, TOK_LT)) {
    do {
      Node *tp = node_new(p->arena, NODE_IDENT, p->cur.line);
      tp->as.ident.name = expect_ident(p, "type parameter");
      nodelist_push(p->arena, &n->as.class_.tparams, tp);
    } while (match(p, TOK_COMMA));
    expect(p, TOK_GT, "'>'");
  }
  if (match(p, TOK_EXTENDS)) { n->as.class_.superclass = parse_type_ref(p); }
  if (match(p, TOK_IMPLEMENTS)) {
    do {
      nodelist_push(p->arena, &n->as.class_.interfaces, parse_type_ref(p));
    } while (match(p, TOK_COMMA));
  }
  n->as.class_.body = parse_block(p);
  add_default_constructor(p, n);
  return n;
}

static Node* parse_interface(Parser *p, int flags) {
  Node *n = node_new(p->arena, NODE_INTERFACE, p->cur.line);
  n->as.interface_.flags = flags;
  parser_next(p);
  n->as.interface_.name = expect_ident(p, "interface name");
  if (match(p, TOK_EXTENDS)) {
    do {
      nodelist_push(p->arena, &n->as.interface_.extends, parse_type_ref(p));
    } while (match(p, TOK_COMMA));
  }
  n->as.interface_.body = parse_block(p);
  return n;
}

static Node* parse_import(Parser *p) {
  Node *n = node_new(p->arena, NODE_IMPORT, p->cur.line);
  parser_next(p);
  n->as.import.name = parse_dotted_name(p);
  expect_semi(p);
  return n;
}

static Node* parse_package(Parser *p) {
  Node *n = node_new(p->arena, NODE_PACKAGE, p->cur.line);
  parser_next(p);
  if (check(p, TOK_IDENT) || is_soft_keyword(p->cur.type) || check(p, TOK_OVERRIDE) || check(p, TOK_STATIC)) { n->as.package.name = parse_dotted_name(p); }
  if (check(p, TOK_LBRACE)) { n->as.package.body = parse_block(p); }
  else { expect_semi(p); }
  return n;
}

static Node* parse_toplevel_inner(Parser *p);

static Node* parse_toplevel(Parser *p) {
  const char *doc = p->cur.doc;
  int doc_length = p->cur.doc_length;
  Node *n = parse_toplevel_inner(p);
  if (n && is_documentable(n->type)) { attach_doc(p, n, doc, doc_length); }
  return n;
}

static Node* parse_toplevel_inner(Parser *p) {
  int flags;
  while (at_metadata(p)) { skip_metadata(p); }
  flags = parse_modifiers(p);
  switch (p->cur.type) {
    case TOK_PACKAGE:   return parse_package(p);
    case TOK_IMPORT:    return parse_import(p);
    case TOK_CLASS:     return parse_class(p, flags);
    case TOK_INTERFACE: return parse_interface(p, flags);
    case TOK_FUNCTION:  return parse_function(p, flags, 1);
    case TOK_VAR:
    case TOK_CONST:     return parse_var(p, flags);
    default:
      error(p, "unexpected token at top level");
  }
  return NULL;
}

static Node* parse_program(Parser *p) {
  Node *n = node_new(p->arena, NODE_PROGRAM, p->cur.line);
  while (p->cur.type != TOK_EOF) {
    nodelist_push(p->arena, &n->as.program.body, parse_toplevel(p));
  }
  return n;
}

void parser_init(Parser *p, Arena *a, const char *src) {
  memset(p, 0, sizeof(*p));
  p->arena = a;
  lexer_init(&p->lx, src);
}

/* The directory of the file being parsed, with its trailing slash: where an include looks for files. */
void parser_set_dir(Parser *p, const char *path) {
  const char *slash = strrchr(path, '/');
  size_t n = slash ? (size_t) (slash - path) + 1 : 0;
  char *dir = arena_alloc(p->arena, n + 1, 1);
  memcpy(dir, path, n);
  dir[n] = '\0';
  p->dir = dir;
}

Node* parser_parse(Parser *p) {
  if (setjmp(p->onerror)) { return NULL; }
  parser_next(p);
  return parse_program(p);
}
