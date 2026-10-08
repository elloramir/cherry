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

/* Writes a random program twice, in ActionScript 3 and in JavaScript, which must print the same. The subset is the one where both
** languages say the same thing: int and uint wrap in 32 bits, Number is a double, and there are loops with labels, break and continue,
** switch with fall-through, try with catch and finally, and functions that return from inside all of it. A difference in what the two
** print is then a difference in the compiler (or in what this writes). `tests/fuzz/fuzz.sh compare` makes many and compares them.
**
**   generate seed out.as out.js [small]
**
** An expression is written in both languages at once, as a Pair. Where the two spell an operation differently, the program is told
** how with a template: $1, $2 and $3 stand for the operands. ActionScript gives int and uint operations a result of type Number, so
** they are wrapped back with int() and uint() where JavaScript uses | 0 and >>> 0. A product has a small number on one side so that
** it stays exact in a double, as ActionScript computes it. */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define TEXT_SIZE 4096
#define NAME_SIZE 16
#define MAX_LOOPS 3
#define VARS 4

typedef enum { INT, UINT, NUMBER, BOOL } Kind;

typedef struct Pair { char as[TEXT_SIZE]; char js[TEXT_SIZE]; } Pair;

static struct {
  unsigned long long seed;
  FILE *as, *js;
  const char *prefix;
  int small, indent, in_function, budget;
  int loops, labels;
  struct { char name[NAME_SIZE]; int labeled; } loop[MAX_LOOPS];
} G;

static const char *const KIND_NAME[] = { "int", "uint", "Number", "Boolean" };
static const char KIND_LETTER[] = { 'i', 'u', 'n', 'b' };
static const char *const LITERALS[][16] = {
  { "0", "1", "2", "3", "7", "10", "255", "65535", "100000", "2147483647", "-1", "-2", "-7", "-100", "-2147483648", "123456789" },
  { "0", "1", "2", "5", "255", "65535", "4294967295", "2147483648", "3000000000", "123456789" },
  { "0", "1", "2.5", "-3.25", "0.1", "100", "1e9", "-7", "3.75", "0.5", "1000000.125", "255", "5e8", "-0.5" },
  { "true", "false" }
};
static const int LITERAL_COUNT[] = { 16, 10, 14, 2 };
static const char *const FACTORS[] = { "2", "3", "5", "7", "9", "10", "100", "255" };

static unsigned rnd(void) {
  G.seed ^= G.seed << 13;
  G.seed ^= G.seed >> 7;
  G.seed ^= G.seed << 17;
  return (unsigned) (G.seed >> 11);
}

static int below(int n) { return (int) (rnd() % (unsigned) n); }

#define expect(x) do { if (!(x)) { fprintf(stderr, "generate.c:%d: assertion '%s' failed\n", __LINE__, #x); abort(); } } while (0)

/* copies a template, replacing $1, $2 and $3 by the operand of that number, written in the language `js` says */
static void fill(char *dst, const char *tpl, int js, const Pair *x, const Pair *y, const Pair *z) {
  const Pair *ops[3] = { x, y, z };
  size_t n = 0;
  for (; *tpl; tpl++) {
    if (*tpl == '$' && tpl[1] >= '1' && tpl[1] <= '3') {
      const char *s = js ? ops[tpl[1] - '1']->js : ops[tpl[1] - '1']->as;
      expect(n + strlen(s) < TEXT_SIZE);
      strcpy(dst + n, s);
      n += strlen(s);
      tpl++;
    } else {
      expect(n + 1 < TEXT_SIZE);
      dst[n++] = *tpl;
    }
  }
  dst[n] = '\0';
}

static void build(Pair *r, const char *as, const char *js, const Pair *x, const Pair *y, const Pair *z) {
  Pair t;
  fill(t.as, as, 0, x, y, z);
  fill(t.js, js, 1, x, y, z);
  *r = t;
}

static void same(Pair *r, const char *text) { snprintf(r->as, TEXT_SIZE, "%s", text); snprintf(r->js, TEXT_SIZE, "%s", text); }

static void variable(Kind k, Pair *r) {
  char name[NAME_SIZE];
  snprintf(name, sizeof name, "%s%c%d", G.prefix, KIND_LETTER[k], below(k == UINT ? 2 : k == NUMBER ? 3 : k == BOOL ? 2 : VARS));
  same(r, name);
}

static void expr(Kind k, int depth, Pair *r);

/* the template pairs of an operation: how each language writes it, indexed by the operator chosen */
typedef struct Op { const char *as, *js; } Op;

static void binary(Kind k, int depth, const Op *ops, int count, Pair *r) {
  Pair a, b;
  const Op *op = &ops[below(count)];
  expr(k, depth - 1, &a);
  expr(k, depth - 1, &b);
  build(r, op->as, op->js, &a, &b, NULL);
}

static void product(Kind k, int depth, Pair *r) {
  Pair a, f;
  expr(k, depth - 1, &a);
  same(&f, FACTORS[below(8)]);
  if (k == INT) { build(r, "int($1 * $2)", "Math.imul($1, $2)", &a, &f, NULL); }
  else { build(r, "uint($1 * $2)", "(Math.imul($1, $2) >>> 0)", &a, &f, NULL); }
}

static void convert(Kind from, Kind to, int depth, Pair *r) {
  Pair a;
  expr(from, depth - 1, &a);
  if (to == INT) { build(r, "int($1)", "($1 | 0)", &a, NULL, NULL); }
  else if (to == UINT) { build(r, "uint($1)", "($1 >>> 0)", &a, NULL, NULL); }
  else { *r = a; }
}

static void ternary(Kind k, int depth, Pair *r) {
  Pair c, a, b;
  expr(BOOL, depth - 1, &c);
  expr(k, depth - 1, &a);
  expr(k, depth - 1, &b);
  build(r, "($1 ? $2 : $3)", "($1 ? $2 : $3)", &c, &a, &b);
}

static void int_expr(int depth, Pair *r) {
  static const Op arith[] = { { "int($1 + $2)", "(($1 + $2) | 0)" }, { "int($1 - $2)", "(($1 - $2) | 0)" } };
  static const Op bits[] = {
    { "($1 & $2)", "($1 & $2)" }, { "($1 | $2)", "($1 | $2)" }, { "($1 ^ $2)", "($1 ^ $2)" },
    { "($1 << $2)", "($1 << $2)" }, { "($1 >> $2)", "($1 >> $2)" }
  };
  static const Op mod[] = { { "int($1 % $2)", "(($1 % $2) | 0)" } };
  Pair a;
  switch (below(11)) {
    case 0: binary(INT, depth, arith, 2, r); return;
    case 1: product(INT, depth, r); return;
    case 2: case 3: binary(INT, depth, bits, 5, r); return;
    case 4: binary(INT, depth, mod, 1, r); return;
    case 5: expr(INT, depth - 1, &a); build(r, "(~$1)", "(~$1)", &a, NULL, NULL); return;
    case 6: expr(INT, depth - 1, &a); build(r, "int(-($1))", "((-($1)) | 0)", &a, NULL, NULL); return;
    case 7: convert(UINT, INT, depth, r); return;
    case 8: convert(NUMBER, INT, depth, r); return;
    default: ternary(INT, depth, r); return;
  }
}

static void uint_expr(int depth, Pair *r) {
  static const Op arith[] = { { "uint($1 + $2)", "(($1 + $2) >>> 0)" }, { "uint($1 - $2)", "(($1 - $2) >>> 0)" } };
  static const Op bits[] = {
    { "uint($1 & $2)", "(($1 & $2) >>> 0)" }, { "uint($1 | $2)", "(($1 | $2) >>> 0)" },
    { "uint($1 ^ $2)", "(($1 ^ $2) >>> 0)" }, { "uint($1 << $2)", "(($1 << $2) >>> 0)" }
  };
  static const Op shift[] = { { "($1 >>> $2)", "($1 >>> $2)" } };
  static const Op mod[] = { { "uint($1 % uint($2 | 1))", "($1 % (($2 | 1) >>> 0))" } };
  Pair a;
  switch (below(9)) {
    case 0: binary(UINT, depth, arith, 2, r); return;
    case 1: product(UINT, depth, r); return;
    case 2: case 3: binary(UINT, depth, bits, 4, r); return;
    case 4: binary(UINT, depth, shift, 1, r); return;
    case 5: binary(UINT, depth, mod, 1, r); return;
    case 6: convert(INT, UINT, depth, r); return;
    case 7: expr(UINT, depth - 1, &a); build(r, "uint(~$1)", "((~$1) >>> 0)", &a, NULL, NULL); return;
    default: ternary(UINT, depth, r); return;
  }
}

static void number_expr(int depth, Pair *r) {
  static const Op arith[] = {
    { "($1 + $2)", "($1 + $2)" }, { "($1 - $2)", "($1 - $2)" }, { "($1 * $2)", "($1 * $2)" },
    { "($1 / $2)", "($1 / $2)" }, { "($1 % $2)", "($1 % $2)" }
  };
  static const char *const unary[] = { "floor", "ceil", "abs" };
  static const char *const pair[] = { "min", "max" };
  Pair a, b;
  char as[64];
  switch (below(8)) {
    case 0: case 1: case 2: binary(NUMBER, depth, arith, 5, r); return;
    case 3: convert(INT, NUMBER, depth, r); return;
    case 4: convert(UINT, NUMBER, depth, r); return;
    case 5:
      expr(NUMBER, depth - 1, &a);
      snprintf(as, sizeof as, "Math.%s($1)", unary[below(3)]);
      build(r, as, as, &a, NULL, NULL);
      return;
    case 6:
      expr(NUMBER, depth - 1, &a);
      expr(NUMBER, depth - 1, &b);
      snprintf(as, sizeof as, "Math.%s($1, $2)", pair[below(2)]);
      build(r, as, as, &a, &b, NULL);
      return;
    default: ternary(NUMBER, depth, r); return;
  }
}

static void bool_expr(int depth, Pair *r) {
  static const char *const compare[] = { "<", "<=", ">", ">=", "==", "!=" };
  static const Op logic[] = { { "($1 && $2)", "($1 && $2)" }, { "($1 || $2)", "($1 || $2)" } };
  Pair a, b;
  char as[32];
  switch (below(6)) {
    case 0: case 1: case 2: {
      Kind k = (Kind) below(3);
      expr(k, depth - 1, &a);
      expr(k, depth - 1, &b);
      snprintf(as, sizeof as, "($1 %s $2)", compare[below(6)]);
      build(r, as, as, &a, &b, NULL);
      return;
    }
    case 3: binary(BOOL, depth, logic, 2, r); return;
    case 4: expr(BOOL, depth - 1, &a); build(r, "(!$1)", "(!$1)", &a, NULL, NULL); return;
    default: ternary(BOOL, depth, r); return;
  }
}

static void expr(Kind k, int depth, Pair *r) {
  if (depth <= 0 || below(5) == 0) {
    if (below(2)) { variable(k, r); } else { same(r, LITERALS[k][below(LITERAL_COUNT[k])]); }
    return;
  }
  switch (k) {
    case INT: int_expr(depth, r); break;
    case UINT: uint_expr(depth, r); break;
    case NUMBER: number_expr(depth, r); break;
    default: bool_expr(depth, r); break;
  }
}

static void line(const char *as, const char *js) {
  int i;
  for (i = 0; i < G.indent; i++) { fputs("  ", G.as); fputs("  ", G.js); }
  fprintf(G.as, "%s\n", as);
  fprintf(G.js, "%s\n", js);
}

static void statement_of(const char *as, const char *js, const Pair *x, const Pair *y) {
  Pair r;
  build(&r, as, js, x, y, NULL);
  line(r.as, r.js);
}

static void both(const char *text) { line(text, text); }

static void block(int depth, int count);

static void assign(void) {
  Kind k = (Kind) below(4);
  Pair target, value;
  variable(k, &target);
  expr(k, 3, &value);
  statement_of("$1 = $2;", "$1 = $2;", &target, &value);
}

/* the compound forms: the 32-bit wrap that JavaScript needs after each is written out */
static void compound(void) {
  static const Op number_ops[] = { { "$1 += $2;", "$1 += $2;" }, { "$1 -= $2;", "$1 -= $2;" }, { "$1 *= $2;", "$1 *= $2;" } };
  static const Op int_ops[] = {
    { "$1 += $2;", "$1 = ($1 + $2) | 0;" }, { "$1 -= $2;", "$1 = ($1 - $2) | 0;" },
    { "$1 &= $2;", "$1 &= $2;" }, { "$1 |= $2;", "$1 |= $2;" }, { "$1 ^= $2;", "$1 ^= $2;" }
  };
  Pair v, e;
  const Op *op;
  switch (below(4)) {
    case 0: variable(INT, &v); expr(INT, 2, &e); op = &int_ops[below(5)]; break;
    case 1: variable(NUMBER, &v); expr(NUMBER, 2, &e); op = &number_ops[below(3)]; break;
    case 2: {
      static const Op step[] = { { "$1++;", "$1 = ($1 + 1) | 0;" }, { "$1--;", "$1 = ($1 - 1) | 0;" } };
      variable(INT, &v); op = &step[below(2)];
      statement_of(op->as, op->js, &v, NULL);
      return;
    }
    default: {
      static const Op step[] = { { "$1++;", "$1 = ($1 + 1) >>> 0;" }, { "$1--;", "$1 = ($1 - 1) >>> 0;" } };
      variable(UINT, &v); op = &step[below(2)];
      statement_of(op->as, op->js, &v, NULL);
      return;
    }
  }
  statement_of(op->as, op->js, &v, &e);
}

static void print(void) {
  Pair v;
  variable((Kind) below(3), &v);
  statement_of("log(String($1));", "log(String($1));", &v, NULL);
}

/* a way out of what is around: a break or a continue of a loop, a return in a function */
static void jump(void) {
  Pair c, v;
  char way[NAME_SIZE * 4], text[NAME_SIZE * 8];
  int target;
  const char *what = below(2) ? "break" : "continue";
  expr(BOOL, 2, &c);
  if (G.in_function && (G.loops == 0 || below(2))) {
    expr(INT, 2, &v);
    build(&c, "if ($1) { return $2; }", "if ($1) { return $2; }", &c, &v, NULL);
    line(c.as, c.js);
    return;
  }
  if (G.loops == 0) { return; }
  target = below(G.loops);
  if (target == G.loops - 1) { snprintf(way, sizeof way, "%s;", what); }
  else if (G.loop[target].labeled) { snprintf(way, sizeof way, "%s %s;", what, G.loop[target].name); }
  else { return; }
  snprintf(text, sizeof text, "if ($1) { %s }", way);
  statement_of(text, text, &c, NULL);
}

static void loop(int depth) {
  char text[NAME_SIZE * 4];
  int id = G.loops, count = 1 + below(5), kind = below(3);
  snprintf(G.loop[id].name, NAME_SIZE, "L%d", G.labels++);
  G.loop[id].labeled = below(2);
  snprintf(text, sizeof text, "c%d = 0;", id);
  both(text);
  if (G.loop[id].labeled) { snprintf(text, sizeof text, "%s:", G.loop[id].name); both(text); }
  if (kind == 0) { snprintf(text, sizeof text, "while (c%d < %d) {", id, count); }
  else if (kind == 1) { snprintf(text, sizeof text, "for (; c%d < %d; ) {", id, count); }
  else { snprintf(text, sizeof text, "do {"); }
  both(text);
  G.indent++;
  snprintf(text, sizeof text, "c%d++;", id);
  both(text);
  G.indent--;
  G.loops++;
  block(depth - 1, 2 + below(3));
  G.loops--;
  if (kind == 2) { snprintf(text, sizeof text, "} while (c%d < %d);", id, count); } else { snprintf(text, sizeof text, "}"); }
  both(text);
}

static void switch_(int depth) {
  Pair e;
  char text[32];
  int cases = 2 + below(3), i;
  expr(INT, 2, &e);
  statement_of("switch (($1) & 3) {", "switch (($1) & 3) {", &e, NULL);
  G.indent++;
  for (i = 0; i < cases; i++) {
    snprintf(text, sizeof text, "case %d:", i);
    both(text);
    block(depth - 1, 1 + below(2));
    if (below(3)) { both("break;"); }
  }
  if (below(2)) { both("default:"); block(depth - 1, 1); }
  G.indent--;
  both("}");
}

static void try_(int depth) {
  Pair c;
  int has_catch = below(3) != 0, has_finally = !has_catch || below(2);
  both("try {");
  block(depth - 1, 1 + below(2));
  if (has_catch) {
    G.indent++;
    expr(BOOL, 2, &c);
    statement_of("if ($1) { throw new Error(\"t\"); }", "if ($1) { throw new Error(\"t\"); }", &c, NULL);
    G.indent--;
    line("} catch (e:Error) {", "} catch (e) {");
    G.indent++;
    both("log(e.message);");
    G.indent--;
    block(depth - 1, 1 + below(2));
  }
  if (has_finally) {
    both("} finally {");
    block(depth - 1, 1 + below(2));
  }
  both("}");
}

static void branch(int depth) {
  Pair c;
  expr(BOOL, 3, &c);
  statement_of("if ($1) {", "if ($1) {", &c, NULL);
  block(depth - 1, 1 + below(2));
  if (below(2)) { both("} else {"); block(depth - 1, 1 + below(2)); }
  both("}");
}

static void statement(int depth) {
  if (G.budget-- <= 0) { assign(); return; }
  switch (depth <= 0 ? below(3) : below(14)) {
    case 0: case 1: assign(); return;
    case 2: compound(); return;
    case 3: case 4: branch(depth); return;
    case 5: case 11: case 12: if (G.loops < MAX_LOOPS) { loop(depth); } else { assign(); } return;
    case 6: switch_(depth); return;
    case 7: case 8: try_(depth); return;
    case 9: case 13: jump(); return;
    default: print(); return;
  }
}

static void block(int depth, int count) {
  G.indent++;
  while (count--) { statement(depth); }
  G.indent--;
}

static void declare(Kind k, int count) {
  int i;
  char as[128], js[128];
  for (i = 0; i < count; i++) {
    const char *value = LITERALS[k][below(LITERAL_COUNT[k])];
    snprintf(as, sizeof as, "var %s%c%d:%s = %s;", G.prefix, KIND_LETTER[k], i, KIND_NAME[k], value);
    snprintf(js, sizeof js, "let %s%c%d = %s;", G.prefix, KIND_LETTER[k], i, value);
    line(as, js);
  }
}

static void declare_all(void) {
  int i;
  char as[64], js[64];
  declare(INT, VARS);
  declare(UINT, 2);
  declare(NUMBER, 3);
  declare(BOOL, 2);
  for (i = 0; i < MAX_LOOPS; i++) {
    snprintf(as, sizeof as, "var c%d:int = 0;", i);
    snprintf(js, sizeof js, "let c%d = 0;", i);
    line(as, js);
  }
}

static void dump(void) {
  static const int counts[] = { VARS, 2, 3, 2 };
  char text[64];
  int k, i;
  for (k = 0; k < 4; k++) {
    for (i = 0; i < counts[k]; i++) {
      snprintf(text, sizeof text, "log(String(%s%c%d));", G.prefix, KIND_LETTER[k], i);
      both(text);
    }
  }
}

static void function(int id) {
  char as[128], js[128];
  G.prefix = "f";
  G.in_function = 1;
  G.budget = G.small ? 4 : 12;
  snprintf(as, sizeof as, "private static function f%d(p:int, q:int):int {", id);
  snprintf(js, sizeof js, "function f%d(p, q) {", id);
  line(as, js);
  G.indent++;
  declare_all();
  both("fi0 = p;");
  both("fi1 = q;");
  G.indent--;
  block(G.small ? 2 : 3, G.small ? 2 : 4 + below(4));
  G.indent++;
  line("return int(fi0 + fi1 + (fn0 > 0 ? 1 : 0));", "return (fi0 + fi1 + (fn0 > 0 ? 1 : 0)) | 0;");
  G.indent--;
  both("}");
  G.in_function = 0;
}

static void program(void) {
  int functions = G.small ? 1 : 1 + below(3), i;
  Pair a, b;
  char text[64];
  fputs("package {\n  public class Main {\n    private static function log(s:String):void { trace(s); }\n", G.as);
  fputs("function log(s) { console.log(s); }\n", G.js);
  G.indent = 2;
  for (i = 0; i < functions; i++) { function(i); }
  G.prefix = "";
  G.budget = G.small ? 6 : 40;
  line("public function Main() {", "{");
  G.indent++;
  declare_all();
  G.indent--;
  block(G.small ? 2 : 4, G.small ? 2 + below(2) : 8 + below(8));
  G.indent++;
  for (i = 0; i < functions; i++) {
    variable(INT, &a);
    variable(INT, &b);
    snprintf(text, sizeof text, "log(String(f%d($1, $2)));", i);
    statement_of(text, text, &a, &b);
  }
  dump();
  G.indent--;
  both("}");
  fputs("  }\n}\n", G.as);
}

int main(int argc, char **argv) {
  int i;
  if (argc < 4) { fprintf(stderr, "usage: generate seed out.as out.js [small]\n"); return 2; }
  G.seed = 0x9E3779B97F4A7C15ull ^ ((unsigned long long) atol(argv[1]) * 0xD1B54A32D192ED03ull);
  for (i = 0; i < 8; i++) { rnd(); }
  G.small = argc > 4;
  G.as = fopen(argv[2], "w");
  G.js = fopen(argv[3], "w");
  if (!G.as || !G.js) { fprintf(stderr, "cannot write the programs\n"); return 2; }
  program();
  fclose(G.as);
  fclose(G.js);
  return 0;
}
