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
#include <stdlib.h>
#include <string.h>

typedef enum {
  TOK_EOF, TOK_ERROR,
  TOK_IDENT, TOK_NUMBER, TOK_STRING,

  TOK_AS, TOK_BREAK, TOK_CASE, TOK_CATCH, TOK_CLASS, TOK_CONST,
  TOK_CONTINUE, TOK_DEFAULT, TOK_DELETE, TOK_DO, TOK_DYNAMIC, TOK_EACH,
  TOK_ELSE, TOK_EXTENDS, TOK_FALSE, TOK_FINAL, TOK_FINALLY, TOK_FOR,
  TOK_FUNCTION, TOK_GET, TOK_IF, TOK_IMPLEMENTS, TOK_IMPORT, TOK_IN,
  TOK_INCLUDE, TOK_INSTANCEOF, TOK_INTERFACE, TOK_INTERNAL, TOK_IS,
  TOK_NAMESPACE, TOK_NATIVE, TOK_NEW, TOK_NULL, TOK_OVERRIDE, TOK_PACKAGE,
  TOK_PRIVATE, TOK_PROTECTED, TOK_PUBLIC, TOK_RETURN, TOK_SET, TOK_STATIC,
  TOK_SUPER, TOK_SWITCH, TOK_THIS, TOK_THROW, TOK_TRUE, TOK_TRY,
  TOK_TYPEOF, TOK_USE, TOK_VAR, TOK_VOID, TOK_WHILE, TOK_WITH,

  TOK_LPAREN, TOK_RPAREN, TOK_LBRACKET, TOK_RBRACKET, TOK_LBRACE, TOK_RBRACE,
  TOK_DOT, TOK_COMMA, TOK_SEMI, TOK_COLON, TOK_DCOLON, TOK_QUESTION,
  TOK_AT, TOK_ELLIPSIS,

  TOK_ASSIGN, TOK_ADD_ASSIGN, TOK_SUB_ASSIGN, TOK_MUL_ASSIGN, TOK_DIV_ASSIGN,
  TOK_MOD_ASSIGN, TOK_SHL_ASSIGN, TOK_SHR_ASSIGN, TOK_USHR_ASSIGN,
  TOK_AND_ASSIGN, TOK_OR_ASSIGN, TOK_XOR_ASSIGN, TOK_LAND_ASSIGN, TOK_LOR_ASSIGN,

  TOK_EQ, TOK_NE, TOK_SEQ, TOK_SNE,
  TOK_LT, TOK_GT, TOK_LE, TOK_GE,
  TOK_ADD, TOK_SUB, TOK_MUL, TOK_DIV, TOK_MOD,
  TOK_AND, TOK_OR, TOK_XOR, TOK_NOT, TOK_BNOT,
  TOK_LAND, TOK_LOR,
  TOK_INC, TOK_DEC,
  TOK_SHL, TOK_SHR, TOK_USHR,

  TOK_COUNT
} TokenType;

typedef struct Token {
  TokenType type;
  const char *start;
  int length;
  int line;
  double number;
  const char *doc;
  int doc_length;
} Token;

typedef struct Lexer {
  const char *src;
  const char *p;
  int line;
  const char *doc;
  const char *doc_end;
} Lexer;

void lexer_init(Lexer *lx, const char *src);
Token lexer_next(Lexer *lx);
const char* token_type_name(TokenType type);

static const char *token_names[] = {
  [TOK_EOF]      = "eof",
  [TOK_ERROR]    = "error",
  [TOK_IDENT]    = "ident",
  [TOK_NUMBER]   = "number",
  [TOK_STRING]   = "string",

  [TOK_AS]         = "as",         [TOK_BREAK]      = "break",
  [TOK_CASE]       = "case",       [TOK_CATCH]      = "catch",
  [TOK_CLASS]      = "class",      [TOK_CONST]      = "const",
  [TOK_CONTINUE]   = "continue",   [TOK_DEFAULT]    = "default",
  [TOK_DELETE]     = "delete",     [TOK_DO]         = "do",
  [TOK_DYNAMIC]    = "dynamic",    [TOK_EACH]       = "each",
  [TOK_ELSE]       = "else",       [TOK_EXTENDS]    = "extends",
  [TOK_FALSE]      = "false",      [TOK_FINAL]      = "final",
  [TOK_FINALLY]    = "finally",    [TOK_FOR]        = "for",
  [TOK_FUNCTION]   = "function",   [TOK_GET]        = "get",
  [TOK_IF]         = "if",         [TOK_IMPLEMENTS] = "implements",
  [TOK_IMPORT]     = "import",     [TOK_IN]         = "in",
  [TOK_INCLUDE]    = "include",    [TOK_INSTANCEOF] = "instanceof",
  [TOK_INTERFACE]  = "interface",  [TOK_INTERNAL]   = "internal",
  [TOK_IS]         = "is",         [TOK_NAMESPACE]  = "namespace",
  [TOK_NATIVE]     = "native",     [TOK_NEW]        = "new",
  [TOK_NULL]       = "null",       [TOK_OVERRIDE]   = "override",
  [TOK_PACKAGE]    = "package",    [TOK_PRIVATE]    = "private",
  [TOK_PROTECTED]  = "protected",  [TOK_PUBLIC]     = "public",
  [TOK_RETURN]     = "return",     [TOK_SET]        = "set",
  [TOK_STATIC]     = "static",     [TOK_SUPER]      = "super",
  [TOK_SWITCH]     = "switch",     [TOK_THIS]       = "this",
  [TOK_THROW]      = "throw",      [TOK_TRUE]       = "true",
  [TOK_TRY]        = "try",        [TOK_TYPEOF]     = "typeof",
  [TOK_USE]        = "use",        [TOK_VAR]        = "var",
  [TOK_VOID]       = "void",       [TOK_WHILE]      = "while",
  [TOK_WITH]       = "with",

  [TOK_LPAREN]   = "(",  [TOK_RPAREN]   = ")",
  [TOK_LBRACKET] = "[",  [TOK_RBRACKET] = "]",
  [TOK_LBRACE]   = "{",  [TOK_RBRACE]   = "}",
  [TOK_DOT]      = ".",  [TOK_COMMA]    = ",",
  [TOK_SEMI]     = ";",  [TOK_COLON]    = ":",
  [TOK_DCOLON]   = "::", [TOK_QUESTION] = "?",
  [TOK_AT]       = "@",  [TOK_ELLIPSIS] = "...",

  [TOK_ASSIGN]     = "=",   [TOK_ADD_ASSIGN] = "+=",
  [TOK_SUB_ASSIGN] = "-=",  [TOK_MUL_ASSIGN] = "*=",
  [TOK_DIV_ASSIGN] = "/=",  [TOK_MOD_ASSIGN] = "%=",
  [TOK_SHL_ASSIGN] = "<<=", [TOK_SHR_ASSIGN] = ">>=",
  [TOK_USHR_ASSIGN]= ">>>=",[TOK_AND_ASSIGN] = "&=",
  [TOK_OR_ASSIGN]  = "|=",  [TOK_XOR_ASSIGN] = "^=",
  [TOK_LAND_ASSIGN] = "&&=", [TOK_LOR_ASSIGN] = "||=",

  [TOK_EQ]  = "==",  [TOK_NE]  = "!=",
  [TOK_SEQ] = "===", [TOK_SNE] = "!==",
  [TOK_LT]  = "<",   [TOK_GT]  = ">",
  [TOK_LE]  = "<=",  [TOK_GE]  = ">=",
  [TOK_ADD] = "+",   [TOK_SUB] = "-",
  [TOK_MUL] = "*",   [TOK_DIV] = "/",
  [TOK_MOD] = "%",   [TOK_AND] = "&",
  [TOK_OR]  = "|",   [TOK_XOR] = "^",
  [TOK_NOT] = "!",   [TOK_BNOT]= "~",
  [TOK_LAND]= "&&",  [TOK_LOR] = "||",
  [TOK_INC] = "++",  [TOK_DEC] = "--",
  [TOK_SHL] = "<<",  [TOK_SHR] = ">>",
  [TOK_USHR]= ">>>",
};

static const struct { const char *name; TokenType type; } keywords[] = {
  { "as",         TOK_AS },         { "break",      TOK_BREAK },
  { "case",       TOK_CASE },       { "catch",      TOK_CATCH },
  { "class",      TOK_CLASS },      { "const",      TOK_CONST },
  { "continue",   TOK_CONTINUE },   { "default",    TOK_DEFAULT },
  { "delete",     TOK_DELETE },     { "do",         TOK_DO },
  { "dynamic",    TOK_DYNAMIC },    { "each",       TOK_EACH },
  { "else",       TOK_ELSE },       { "extends",    TOK_EXTENDS },
  { "false",      TOK_FALSE },      { "final",      TOK_FINAL },
  { "finally",    TOK_FINALLY },    { "for",        TOK_FOR },
  { "function",   TOK_FUNCTION },   { "get",        TOK_GET },
  { "if",         TOK_IF },         { "implements", TOK_IMPLEMENTS },
  { "import",     TOK_IMPORT },     { "in",         TOK_IN },
  { "include",    TOK_INCLUDE },    { "instanceof", TOK_INSTANCEOF },
  { "interface",  TOK_INTERFACE },  { "internal",   TOK_INTERNAL },
  { "is",         TOK_IS },         { "namespace",  TOK_NAMESPACE },
  { "native",     TOK_NATIVE },     { "new",        TOK_NEW },
  { "null",       TOK_NULL },       { "override",   TOK_OVERRIDE },
  { "package",    TOK_PACKAGE },    { "private",    TOK_PRIVATE },
  { "protected",  TOK_PROTECTED },  { "public",     TOK_PUBLIC },
  { "return",     TOK_RETURN },     { "set",        TOK_SET },
  { "static",     TOK_STATIC },     { "super",      TOK_SUPER },
  { "switch",     TOK_SWITCH },     { "this",       TOK_THIS },
  { "throw",      TOK_THROW },      { "true",       TOK_TRUE },
  { "try",        TOK_TRY },        { "typeof",     TOK_TYPEOF },
  { "use",        TOK_USE },        { "var",        TOK_VAR },
  { "void",       TOK_VOID },       { "while",      TOK_WHILE },
  { "with",       TOK_WITH },
};

static int is_ident_start(int c) {
  return isalpha(c) || c == '_' || c == '$';
}

static int is_ident_part(int c) {
  return isalnum(c) || c == '_' || c == '$';
}

static Token make(Token t, Lexer *lx, TokenType type) {
  t.type = type;
  t.length = (int) (lx->p - t.start);
  return t;
}

static TokenType keyword_type(const char *s, int len) {
  size_t i;
  for (i = 0; i < sizeof(keywords) / sizeof(*keywords); i++) {
    if ((int) strlen(keywords[i].name) == len &&
        memcmp(keywords[i].name, s, (size_t) len) == 0) {
      return keywords[i].type;
    }
  }
  return TOK_IDENT;
}

static Token scan_ident(Lexer *lx, Token t) {
  while (is_ident_part((unsigned char) *lx->p)) { lx->p++; }
  t.length = (int) (lx->p - t.start);
  t.type = keyword_type(t.start, t.length);
  return t;
}

static Token scan_number(Lexer *lx, Token t) {
  if (lx->p[0] == '0' && (lx->p[1] == 'x' || lx->p[1] == 'X')) {
    lx->p += 2;
    while (isxdigit((unsigned char) *lx->p)) { lx->p++; }
    t.number = (double) strtoul(t.start, NULL, 16);
  } else {
    while (isdigit((unsigned char) *lx->p)) { lx->p++; }
    if (*lx->p == '.') {
      lx->p++;
      while (isdigit((unsigned char) *lx->p)) { lx->p++; }
    }
    if (*lx->p == 'e' || *lx->p == 'E') {
      lx->p++;
      if (*lx->p == '+' || *lx->p == '-') { lx->p++; }
      while (isdigit((unsigned char) *lx->p)) { lx->p++; }
    }
    t.number = strtod(t.start, NULL);
  }
  return make(t, lx, TOK_NUMBER);
}

static Token scan_string(Lexer *lx, Token t) {
  int quote = *lx->p++;
  while (*lx->p && *lx->p != quote) {
    if (*lx->p == '\n') { return make(t, lx, TOK_ERROR); }
    if (*lx->p == '\\' && lx->p[1]) { lx->p++; }
    if (*lx->p == '\n') { lx->line++; }
    lx->p++;
  }
  if (*lx->p != quote) { return make(t, lx, TOK_ERROR); }
  lx->p++;
  return make(t, lx, TOK_STRING);
}

static Token scan_operator(Lexer *lx, Token t) {
  int c = *lx->p++;
  switch (c) {
    case '(': return make(t, lx, TOK_LPAREN);
    case ')': return make(t, lx, TOK_RPAREN);
    case '[': return make(t, lx, TOK_LBRACKET);
    case ']': return make(t, lx, TOK_RBRACKET);
    case '{': return make(t, lx, TOK_LBRACE);
    case '}': return make(t, lx, TOK_RBRACE);
    case ',': return make(t, lx, TOK_COMMA);
    case ';': return make(t, lx, TOK_SEMI);
    case '?': return make(t, lx, TOK_QUESTION);
    case '@': return make(t, lx, TOK_AT);
    case '~': return make(t, lx, TOK_BNOT);

    case '.':
      if (lx->p[0] == '.' && lx->p[1] == '.') { lx->p += 2; return make(t, lx, TOK_ELLIPSIS); }
      return make(t, lx, TOK_DOT);

    case ':':
      if (*lx->p == ':') { lx->p++; return make(t, lx, TOK_DCOLON); }
      return make(t, lx, TOK_COLON);

    case '=':
      if (*lx->p == '=') {
        lx->p++;
        if (*lx->p == '=') { lx->p++; return make(t, lx, TOK_SEQ); }
        return make(t, lx, TOK_EQ);
      }
      return make(t, lx, TOK_ASSIGN);

    case '!':
      if (*lx->p == '=') {
        lx->p++;
        if (*lx->p == '=') { lx->p++; return make(t, lx, TOK_SNE); }
        return make(t, lx, TOK_NE);
      }
      return make(t, lx, TOK_NOT);

    case '+':
      if (*lx->p == '+') { lx->p++; return make(t, lx, TOK_INC); }
      if (*lx->p == '=') { lx->p++; return make(t, lx, TOK_ADD_ASSIGN); }
      return make(t, lx, TOK_ADD);

    case '-':
      if (*lx->p == '-') { lx->p++; return make(t, lx, TOK_DEC); }
      if (*lx->p == '=') { lx->p++; return make(t, lx, TOK_SUB_ASSIGN); }
      return make(t, lx, TOK_SUB);

    case '*':
      if (*lx->p == '=') { lx->p++; return make(t, lx, TOK_MUL_ASSIGN); }
      return make(t, lx, TOK_MUL);

    case '/':
      if (*lx->p == '=') { lx->p++; return make(t, lx, TOK_DIV_ASSIGN); }
      return make(t, lx, TOK_DIV);

    case '%':
      if (*lx->p == '=') { lx->p++; return make(t, lx, TOK_MOD_ASSIGN); }
      return make(t, lx, TOK_MOD);

    case '&':
      if (*lx->p == '&') {
        lx->p++;
        if (*lx->p == '=') { lx->p++; return make(t, lx, TOK_LAND_ASSIGN); }
        return make(t, lx, TOK_LAND);
      }
      if (*lx->p == '=') { lx->p++; return make(t, lx, TOK_AND_ASSIGN); }
      return make(t, lx, TOK_AND);

    case '|':
      if (*lx->p == '|') {
        lx->p++;
        if (*lx->p == '=') { lx->p++; return make(t, lx, TOK_LOR_ASSIGN); }
        return make(t, lx, TOK_LOR);
      }
      if (*lx->p == '=') { lx->p++; return make(t, lx, TOK_OR_ASSIGN); }
      return make(t, lx, TOK_OR);

    case '^':
      if (*lx->p == '=') { lx->p++; return make(t, lx, TOK_XOR_ASSIGN); }
      return make(t, lx, TOK_XOR);

    case '<':
      if (*lx->p == '<') {
        lx->p++;
        if (*lx->p == '=') { lx->p++; return make(t, lx, TOK_SHL_ASSIGN); }
        return make(t, lx, TOK_SHL);
      }
      if (*lx->p == '=') { lx->p++; return make(t, lx, TOK_LE); }
      return make(t, lx, TOK_LT);

    case '>':
      if (*lx->p == '>') {
        lx->p++;
        if (*lx->p == '>') {
          lx->p++;
          if (*lx->p == '=') { lx->p++; return make(t, lx, TOK_USHR_ASSIGN); }
          return make(t, lx, TOK_USHR);
        }
        if (*lx->p == '=') { lx->p++; return make(t, lx, TOK_SHR_ASSIGN); }
        return make(t, lx, TOK_SHR);
      }
      if (*lx->p == '=') { lx->p++; return make(t, lx, TOK_GE); }
      return make(t, lx, TOK_GT);
  }
  return make(t, lx, TOK_ERROR);
}

void lexer_init(Lexer *lx, const char *src) {
  lx->src = src;
  lx->p = src;
  lx->line = 1;
  lx->doc = NULL;
  lx->doc_end = NULL;
}

Token lexer_next(Lexer *lx) {
  Token t;
  int c;

  /* Every comment between two tokens is kept as one span, so a declaration
  ** can pick up whatever was written right above it. */
  lx->doc = NULL;
  lx->doc_end = NULL;

  for (;;) {
    c = (unsigned char) *lx->p;
    if (c == ' ' || c == '\t' || c == '\r') { lx->p++; continue; }
    if (c == '\n') { lx->line++; lx->p++; continue; }
    if (c == '/' && lx->p[1] == '/') {
      if (!lx->doc) { lx->doc = lx->p; }
      while (*lx->p && *lx->p != '\n') { lx->p++; }
      lx->doc_end = lx->p;
      continue;
    }
    if (c == '/' && lx->p[1] == '*') {
      if (!lx->doc) { lx->doc = lx->p; }
      lx->p += 2;
      while (*lx->p && !(lx->p[0] == '*' && lx->p[1] == '/')) {
        if (*lx->p == '\n') { lx->line++; }
        lx->p++;
      }
      if (*lx->p) { lx->p += 2; }
      lx->doc_end = lx->p;
      continue;
    }
    break;
  }

  t.type = TOK_ERROR;
  t.start = lx->p;
  t.length = 0;
  t.line = lx->line;
  t.number = 0;
  t.doc = lx->doc;
  t.doc_length = lx->doc ? (int) (lx->doc_end - lx->doc) : 0;

  if (c == '\0') { return make(t, lx, TOK_EOF); }
  if (is_ident_start(c)) { return scan_ident(lx, t); }
  if (isdigit(c) || (c == '.' && isdigit((unsigned char) lx->p[1]))) {
    return scan_number(lx, t);
  }
  if (c == '"' || c == '\'') { return scan_string(lx, t); }
  return scan_operator(lx, t);
}

const char* token_type_name(TokenType type) {
  return token_names[type];
}
