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

package cherry.lua {
  /**
   * Turns a chunk into a LuaProto: names are resolved here to a slot of the function (LOCAL), a variable of an enclosing function
   * (UPVAL) or a global (GLOBAL), so running never looks a name up.
   *
   * Nodes: BIN `n` is the operator, `a` and `b` the operands; CALL `a` the function and `x` the arguments; METHOD `a` the object, `s`
   * the name, `x` the arguments; INDEX `a[b]`; TABLE `x` holds ITEM (`a`) and PAIR (`a` = `b`) nodes; FUNC `v` is the proto.
   * Statements: S_LOCAL `x` slots, `y` values; S_ASSIGN `x` targets, `y` values; S_IF `x` conditions, `z` blocks, `y` the else block;
   * S_FORNUM `n` slot, `a` `b` `c` start, limit, step, `x` the body; S_FORIN `z` slots, `y` values, `x` the body.
   */
  internal class LuaParser {
    private var lx:LuaLexer;
    private var fs:LuaFuncState;
    private var chunk:String;

    public function LuaParser(src:String, chunk:String) {
      this.chunk = chunk;
      lx = new LuaLexer(src, chunk);
    }

    /** The main function of the chunk: no parameters, any number of extra arguments. */
    public function parse():LuaProto {
      lx.next();
      fs = new LuaFuncState(null);
      fs.isVararg = true;
      var body:Array = block();
      if (lx.t != "eof") { throw lx.error("'<eof>' expected", lx.describe()); }
      return finish(body, "main chunk", 0);
    }

    private function finish(body:Array, name:String, line:int):LuaProto {
      var p:LuaProto = new LuaProto();
      p.params = fs.params;
      p.isVararg = fs.isVararg;
      p.slots = fs.slots;
      p.body = body;
      p.name = name;
      p.chunk = chunk;
      p.line = line;
      for (var i:int = 0; i < fs.ups.length; i++) {
        p.upFromLocal.push(fs.ups[i].fromLocal);
        p.upIndex.push(fs.ups[i].index);
      }
      return p;
    }

    private function check(t:String):void {
      if (lx.t != t) { throw lx.error("'" + t + "' expected", lx.describe()); }
    }

    private function accept(t:String):Boolean {
      if (lx.t == t) { lx.next(); return true; }
      return false;
    }

    private function expect(t:String):void {
      check(t);
      lx.next();
    }

    private function expectClose(t:String, open:String, line:int):void {
      if (lx.t != t) {
        if (line == lx.line) { throw lx.error("'" + t + "' expected", lx.describe()); }
        throw lx.error("'" + t + "' expected (to close '" + open + "' at line " + line + ")", lx.describe());
      }
      lx.next();
    }

    private function name():String {
      check("name");
      var s:String = lx.v;
      lx.next();
      return s;
    }

    private function endOfBlock():Boolean {
      var t:String = lx.t;
      return t == "eof" || t == "end" || t == "else" || t == "elseif" || t == "until";
    }

    private function block():Array {
      var mark:int = fs.actives.length;
      var out:Array = new Array();
      while (!endOfBlock()) {
        if (lx.t == "return") { out.push(returnStat()); break; }
        var st:LuaNode = statement();
        if (st != null) { out.push(st); }
      }
      fs.actives.length = mark;
      return out;
    }

    private function statement():LuaNode {
      var line:int = lx.line;
      switch (lx.t) {
        case ";": lx.next(); return null;
        case "if": return ifStat(line);
        case "while": {
          lx.next();
          var w:LuaNode = new LuaNode(LuaNode.S_WHILE, line);
          w.a = expr();
          expect("do");
          w.x = block();
          expectClose("end", "while", line);
          return w;
        }
        case "do": {
          lx.next();
          var d:LuaNode = new LuaNode(LuaNode.S_DO, line);
          d.x = block();
          expectClose("end", "do", line);
          return d;
        }
        case "for": return forStat(line);
        case "repeat": {
          lx.next();
          var r:LuaNode = new LuaNode(LuaNode.S_REPEAT, line);
          var mark:int = fs.actives.length;
          var body:Array = new Array();
          while (!endOfBlock()) {
            if (lx.t == "return") { body.push(returnStat()); break; }
            var st:LuaNode = statement();
            if (st != null) { body.push(st); }
          }
          expectClose("until", "repeat", line);
          r.x = body;
          r.a = expr();
          fs.actives.length = mark;
          return r;
        }
        case "function": return funcStat(line);
        case "local":
          lx.next();
          if (accept("function")) { return localFunc(line); }
          return localStat(line);
        case "break": lx.next(); return new LuaNode(LuaNode.S_BREAK, line);
        case "goto": throw lx.error("goto is not supported", lx.describe());
        case "::": throw lx.error("labels are not supported", lx.describe());
        default: return exprStat(line);
      }
    }

    private function returnStat():LuaNode {
      var n:LuaNode = new LuaNode(LuaNode.S_RETURN, lx.line);
      lx.next();
      n.x = new Array();
      if (!endOfBlock() && lx.t != ";") { n.x = exprList(); }
      accept(";");
      return n;
    }

    private function ifStat(line:int):LuaNode {
      var n:LuaNode = new LuaNode(LuaNode.S_IF, line);
      n.x = new Array();
      n.z = new Array();
      lx.next();
      n.x.push(expr());
      expect("then");
      n.z.push(block());
      for (;;) {
        if (lx.t == "elseif") {
          lx.next();
          n.x.push(expr());
          expect("then");
          n.z.push(block());
        } else if (lx.t == "else") {
          lx.next();
          n.y = block();
          expectClose("end", "if", line);
          return n;
        } else {
          expectClose("end", "if", line);
          return n;
        }
      }
      return n;
    }

    private function forStat(line:int):LuaNode {
      lx.next();
      var first:String = name();
      var mark:int = fs.actives.length;
      if (lx.t == "=") {
        lx.next();
        var n:LuaNode = new LuaNode(LuaNode.S_FORNUM, line);
        n.a = expr();
        expect(",");
        n.b = expr();
        if (accept(",")) { n.c = expr(); }
        n.n = fs.declare(first);
        expect("do");
        n.x = block();
        expectClose("end", "for", line);
        fs.actives.length = mark;
        return n;
      }
      var names:Array = [first];
      while (accept(",")) { names.push(name()); }
      expect("in");
      var g:LuaNode = new LuaNode(LuaNode.S_FORIN, line);
      g.y = exprList();
      g.z = new Array();
      for (var i:int = 0; i < names.length; i++) { g.z.push(fs.declare(names[i])); }
      g.n = fs.declare("(for state)");
      expect("do");
      g.x = block();
      expectClose("end", "for", line);
      fs.actives.length = mark;
      return g;
    }

    private function funcStat(line:int):LuaNode {
      lx.next();
      var path:String = name();
      var target:LuaNode = variable(path, line);
      var isMethod:Boolean = false;
      while (lx.t == "." || lx.t == ":") {
        var colon:Boolean = lx.t == ":";
        lx.next();
        var key:String = name();
        var idx:LuaNode = new LuaNode(LuaNode.INDEX, line);
        idx.a = target;
        idx.b = str(key, line);
        target = idx;
        path += (colon ? ":" : ".") + key;
        if (colon) { isMethod = true; break; }
      }
      var f:LuaNode = funcBody(isMethod, path, line);
      var a:LuaNode = new LuaNode(LuaNode.S_ASSIGN, line);
      a.x = [target];
      a.y = [f];
      return a;
    }

    private function localFunc(line:int):LuaNode {
      var nm:String = name();
      var n:LuaNode = new LuaNode(LuaNode.S_LOCALFUNC, line);
      n.n = fs.declare(nm);
      n.a = funcBody(false, nm, line);
      return n;
    }

    private function localStat(line:int):LuaNode {
      var names:Array = new Array();
      do {
        names.push(name());
        if (accept("<")) {
          var attr:String = name();
          if (attr != "const" && attr != "close") { throw lx.error("unknown attribute '" + attr + "'"); }
          expect(">");
        }
      } while (accept(","));
      var n:LuaNode = new LuaNode(LuaNode.S_LOCAL, line);
      n.y = accept("=") ? exprList() : new Array();
      n.x = new Array();
      for (var i:int = 0; i < names.length; i++) { n.x.push(fs.declare(names[i])); }
      return n;
    }

    private function exprStat(line:int):LuaNode {
      var e:LuaNode = suffixed();
      if (lx.t == "=" || lx.t == ",") {
        var targets:Array = [e];
        while (accept(",")) { targets.push(suffixed()); }
        expect("=");
        for (var i:int = 0; i < targets.length; i++) {
          var k:int = targets[i].k;
          if (k != LuaNode.LOCAL && k != LuaNode.UPVAL && k != LuaNode.GLOBAL && k != LuaNode.INDEX) { throw lx.error("syntax error", lx.describe()); }
        }
        var a:LuaNode = new LuaNode(LuaNode.S_ASSIGN, line);
        a.x = targets;
        a.y = exprList();
        return a;
      }
      if (e.k != LuaNode.CALL && e.k != LuaNode.METHOD) { throw lx.error("syntax error", lx.describe()); }
      var c:LuaNode = new LuaNode(LuaNode.S_CALL, line);
      c.a = e;
      return c;
    }

    private function exprList():Array {
      var list:Array = [expr()];
      while (accept(",")) { list.push(expr()); }
      return list;
    }

    private function str(s:String, line:int):LuaNode {
      var n:LuaNode = new LuaNode(LuaNode.STR, line);
      n.s = s;
      return n;
    }

    private function variable(nm:String, line:int):LuaNode {
      var slot:int = fs.findLocal(nm);
      if (slot >= 0) {
        var l:LuaNode = new LuaNode(LuaNode.LOCAL, line);
        l.n = slot;
        l.s = nm;
        return l;
      }
      var up:int = findUp(fs, nm);
      if (up >= 0) {
        var u:LuaNode = new LuaNode(LuaNode.UPVAL, line);
        u.n = up;
        u.s = nm;
        return u;
      }
      var g:LuaNode = new LuaNode(LuaNode.GLOBAL, line);
      g.s = nm;
      return g;
    }

    private function findUp(f:LuaFuncState, nm:String):int {
      for (var i:int = 0; i < f.ups.length; i++) { if (f.ups[i].name == nm) { return i; } }
      if (f.parent == null) { return -1; }
      var slot:int = f.parent.findLocal(nm);
      if (slot >= 0) { return f.addUp(nm, true, slot); }
      var u:int = findUp(f.parent, nm);
      if (u < 0) { return -1; }
      return f.addUp(nm, false, u);
    }

    private function primary():LuaNode {
      var line:int = lx.line;
      if (lx.t == "name") {
        var nm:String = lx.v;
        lx.next();
        return variable(nm, line);
      }
      if (lx.t == "(") {
        lx.next();
        var e:LuaNode = expr();
        expectClose(")", "(", line);
        var p:LuaNode = new LuaNode(LuaNode.PAREN, line);
        p.a = e;
        return p;
      }
      throw lx.error("unexpected symbol", lx.describe());
    }

    private function suffixed():LuaNode {
      var e:LuaNode = primary();
      for (;;) {
        var line:int = lx.line;
        switch (lx.t) {
          case ".": {
            lx.next();
            var i1:LuaNode = new LuaNode(LuaNode.INDEX, line);
            i1.a = e;
            i1.b = str(name(), line);
            e = i1;
            break;
          }
          case "[": {
            lx.next();
            var i2:LuaNode = new LuaNode(LuaNode.INDEX, line);
            i2.a = e;
            i2.b = expr();
            expect("]");
            e = i2;
            break;
          }
          case ":": {
            lx.next();
            var m:LuaNode = new LuaNode(LuaNode.METHOD, line);
            m.a = e;
            m.s = name();
            m.x = callArgs();
            e = m;
            break;
          }
          case "(": case "string": case "{": {
            var c:LuaNode = new LuaNode(LuaNode.CALL, line);
            c.a = e;
            c.x = callArgs();
            e = c;
            break;
          }
          default: return e;
        }
      }
      return e;
    }

    private function callArgs():Array {
      var line:int = lx.line;
      if (lx.t == "string") {
        var s:LuaNode = str(lx.v, line);
        lx.next();
        return [s];
      }
      if (lx.t == "{") { return [tableCons()]; }
      if (lx.t != "(") { throw lx.error("function arguments expected", lx.describe()); }
      lx.next();
      if (accept(")")) { return new Array(); }
      var args:Array = exprList();
      expectClose(")", "(", line);
      return args;
    }

    private function tableCons():LuaNode {
      var line:int = lx.line;
      var n:LuaNode = new LuaNode(LuaNode.TABLE, line);
      n.x = new Array();
      expect("{");
      while (lx.t != "}") {
        var item:LuaNode;
        if (lx.t == "name" && lx.peek() == "=") {
          item = new LuaNode(LuaNode.PAIR, lx.line);
          item.a = str(lx.v, lx.line);
          lx.next();
          lx.next();
          item.b = expr();
        } else if (lx.t == "[") {
          lx.next();
          item = new LuaNode(LuaNode.PAIR, lx.line);
          item.a = expr();
          expect("]");
          expect("=");
          item.b = expr();
        } else {
          item = new LuaNode(LuaNode.ITEM, lx.line);
          item.a = expr();
        }
        n.x.push(item);
        if (!accept(",") && !accept(";")) { break; }
      }
      expectClose("}", "{", line);
      return n;
    }

    private function funcBody(isMethod:Boolean, nm:String, line:int):LuaNode {
      var outer:LuaFuncState = fs;
      fs = new LuaFuncState(outer);
      if (isMethod) { fs.declare("self"); fs.params++; }
      expect("(");
      if (lx.t != ")") {
        do {
          if (lx.t == "...") { lx.next(); fs.isVararg = true; break; }
          fs.declare(name());
          fs.params++;
        } while (accept(","));
      }
      expect(")");
      var body:Array = block();
      expectClose("end", "function", line);
      var f:LuaNode = new LuaNode(LuaNode.FUNC, line);
      f.v = finish(body, nm, line);
      fs = outer;
      return f;
    }

    private function simple():LuaNode {
      var line:int = lx.line;
      var n:LuaNode;
      switch (lx.t) {
        case "number": n = new LuaNode(LuaNode.NUM, line); n.n = lx.v; lx.next(); return n;
        case "string": n = str(lx.v, line); lx.next(); return n;
        case "nil": lx.next(); return new LuaNode(LuaNode.NIL, line);
        case "true": lx.next(); return new LuaNode(LuaNode.TRUE, line);
        case "false": lx.next(); return new LuaNode(LuaNode.FALSE, line);
        case "...":
          if (!fs.isVararg) { throw lx.error("cannot use '...' outside a vararg function", "'...'"); }
          lx.next();
          return new LuaNode(LuaNode.VARARG, line);
        case "{": return tableCons();
        case "function": lx.next(); return funcBody(false, "anonymous", line);
        default: return suffixed();
      }
    }

    private static function binOp(t:String):int {
      switch (t) {
        case "+": return LuaNode.ADD;
        case "-": return LuaNode.SUB;
        case "*": return LuaNode.MUL;
        case "/": return LuaNode.DIV;
        case "%": return LuaNode.MOD;
        case "^": return LuaNode.POW;
        case "//": return LuaNode.IDIV;
        case "..": return LuaNode.CONCAT;
        case "==": return LuaNode.EQ;
        case "~=": return LuaNode.NE;
        case "<": return LuaNode.LT;
        case "<=": return LuaNode.LE;
        case ">": return LuaNode.GT;
        case ">=": return LuaNode.GE;
        case "&": return LuaNode.BAND;
        case "|": return LuaNode.BOR;
        case "~": return LuaNode.BXOR;
        case "<<": return LuaNode.SHL;
        case ">>": return LuaNode.SHR;
        default: return 0;
      }
    }

    private static function leftPrec(t:String):int {
      switch (t) {
        case "or": return 1;
        case "and": return 2;
        case "<": case ">": case "<=": case ">=": case "~=": case "==": return 3;
        case "|": return 4;
        case "~": return 5;
        case "&": return 6;
        case "<<": case ">>": return 7;
        case "..": return 9;
        case "+": case "-": return 10;
        case "*": case "/": case "//": case "%": return 11;
        case "^": return 14;
        default: return 0;
      }
    }

    private static function rightPrec(t:String):int {
      if (t == "..") { return 8; }
      if (t == "^") { return 13; }
      return leftPrec(t);
    }

    private static const UNARY_PREC:int = 12;

    private function expr(limit:int = 0):LuaNode {
      var line:int = lx.line;
      var left:LuaNode;
      var t:String = lx.t;
      if (t == "not" || t == "-" || t == "#" || t == "~") {
        lx.next();
        var operand:LuaNode = expr(UNARY_PREC);
        left = new LuaNode(t == "not" ? LuaNode.NOT : (t == "-" ? LuaNode.NEG : (t == "#" ? LuaNode.LEN : LuaNode.BNOT)), line);
        left.a = operand;
        if (left.k == LuaNode.NEG && operand.k == LuaNode.NUM) {
          left = new LuaNode(LuaNode.NUM, line);
          left.n = -operand.n;
        }
      } else {
        left = simple();
      }
      for (;;) {
        var op:String = lx.t;
        var lp:int = leftPrec(op);
        if (lp == 0 || lp <= limit) { break; }
        var opLine:int = lx.line;
        lx.next();
        var right:LuaNode = expr(rightPrec(op));
        var n:LuaNode;
        if (op == "and") { n = new LuaNode(LuaNode.AND, opLine); }
        else if (op == "or") { n = new LuaNode(LuaNode.OR, opLine); }
        else { n = new LuaNode(LuaNode.BIN, opLine); n.n = binOp(op); }
        n.a = left;
        n.b = right;
        left = n;
      }
      return left;
    }
  }
}
