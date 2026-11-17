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
  /** Runs the syntax tree: the values, the operators with their metamethods, and calls. Everything of one interpreter lives here. */
  internal class LuaVM {
    public static const MAX_DEPTH:int = 200;

    public var globals:LuaTable = new LuaTable();
    public var strMeta:LuaTable;
    public var line:int = 0;
    public var chunk:String = "?";
    public var ret:Array;
    private var depth:int = 0;
    private var ids:int = 0;
    private static const EMPTY:Array = [];
    private static const ARITH:Array = [null, "__add", "__sub", "__mul", "__div", "__mod", "__pow", "__idiv"];
    private static const BITS:Array = [null, "__band", "__bor", "__bxor", "__shl", "__shr"];

    public function LuaVM() {
      LuaStd.install(this);
    }

    public static function truthy(v:*):Boolean {
      if (v == null) { return false; }
      if (v is Boolean) { var b:Boolean = v; return b; }
      return true;
    }

    public static function typeName(v:*):String {
      if (v == null) { return "nil"; }
      if (v is Boolean) { return "boolean"; }
      if (v is Number) { return "number"; }
      if (v is String) { return "string"; }
      if (v is LuaTable) { return "table"; }
      return "function";
    }

    public function error(msg:String):LuaError {
      return new LuaError(chunk + ":" + line + ": " + msg);
    }

    private function rtError(f:LuaFrame, n:LuaNode, msg:String):LuaError {
      return new LuaError(f.fn.proto.chunk + ":" + n.line + ": " + msg);
    }

    public function parse(src:String, name:String):LuaFunction {
      var proto:LuaProto = new LuaParser(src, name).parse();
      return new LuaFunction(proto, new Array());
    }

    public function tostr(v:*):String {
      if (v == null) { return "nil"; }
      if (v is Boolean) { var b:Boolean = v; return b ? "true" : "false"; }
      if (v is Number) { var n:Number = v; return LuaStr.number(n); }
      if (v is String) { var s:String = v; return s; }
      if (v is LuaTable) {
        var t:LuaTable = v;
        var h:* = meta(t, "__tostring");
        if (h != null) {
          var r:* = first(call(h, [t]));
          if (!(r is String)) { throw error("'__tostring' must return a string"); }
          return r;
        }
        if (t.uid == 0) { t.uid = ++ids; }
        return "table: 0x" + hex(t.uid);
      }
      if (v is LuaFunction) {
        var lf:LuaFunction = v;
        if (lf.uid == 0) { lf.uid = ++ids; }
        return "function: 0x" + hex(lf.uid);
      }
      return "function: builtin";
    }

    private function hex(n:int):String {
      var s:String = (0x5a0000 + n * 32).toString(16);
      return s;
    }

    public function meta(v:*, event:String):* {
      if (v is LuaTable) {
        var t:LuaTable = v;
        return t.meta == null ? null : t.meta.get(event);
      }
      if (v is String && strMeta != null) { return strMeta.get(event); }
      return null;
    }

    public static function first(r:Array):* { return r.length > 0 ? r[0] : null; }

    public function call(f:*, args:Array):Array {
      if (f is LuaFunction) { return callLua(f, args); }
      if (f is Function) {
        var r:* = f(args);
        if (r is Array) { return r; }
        if (r === undefined) { return EMPTY; }
        return [r];
      }
      var h:* = meta(f, "__call");
      if (h == null) { throw error("attempt to call a " + typeName(f) + " value"); }
      return call(h, [f].concat(args));
    }

    private function callLua(fn:LuaFunction, args:Array):Array {
      var p:LuaProto = fn.proto;
      if (depth >= MAX_DEPTH) { throw error("stack overflow"); }
      var f:LuaFrame = new LuaFrame();
      var regs:Array = new Array();
      regs.length = p.slots;
      var np:int = p.params;
      for (var i:int = 0; i < np; i++) {
        var c:LuaCell = new LuaCell();
        c.v = i < args.length ? args[i] : null;
        regs[i] = c;
      }
      f.regs = regs;
      f.fn = fn;
      if (p.isVararg) { f.varargs = args.length > np ? args.slice(np) : EMPTY; }
      depth++;
      try {
        var st:int = exec(p.body, f);
        depth--;
        if (st == 2) { var r:Array = ret; ret = null; return r; }
        return EMPTY;
      } catch (e:*) {
        depth--;
        throw e;
      }
      return EMPTY;
    }

    public function get callDepth():int { return depth; }
    public function set callDepth(d:int):void { depth = d; }

    public function index(start:*, key:*, f:LuaFrame, n:LuaNode):* {
      var cur:* = start;
      for (var loop:int = 0; loop < 100; loop++) {
        var h:*;
        if (cur is LuaTable) {
          var t:LuaTable = cur;
          var v:* = t.get(key);
          if (v != null || t.meta == null) { return v; }
          h = t.meta.get("__index");
          if (h == null) { return null; }
        } else if (cur is String) {
          h = strMeta == null ? null : strMeta.get("__index");
          if (h == null) { throw describeError(f, n, "index", cur); }
        } else {
          throw describeError(f, n, "index", cur);
        }
        if (h is Function || h is LuaFunction) { return first(call(h, [cur, key])); }
        cur = h;
      }
      throw error("'__index' chain too long; possible loop");
    }

    public function setIndex(start:*, key:*, val:*, f:LuaFrame, n:LuaNode):void {
      var cur:* = start;
      for (var loop:int = 0; loop < 100; loop++) {
        if (!(cur is LuaTable)) { throw describeError(f, n, "index", cur); }
        var t:LuaTable = cur;
        var h:* = null;
        if (t.meta != null) {
          h = t.meta.get("__newindex");
          if (h != null && t.get(key) != null) { h = null; }
        }
        if (h == null) {
          try { t.set(key, val); } catch (e:LuaError) { if (f != null) { throw rtError(f, n, e.message); } throw e; }
          return;
        }
        if (h is Function || h is LuaFunction) { call(h, [cur, key, val]); return; }
        cur = h;
      }
      throw error("'__newindex' chain too long; possible loop");
    }

    private function describeError(f:LuaFrame, n:LuaNode, what:String, v:*):LuaError {
      var d:String = "";
      if (n != null && n.k == LuaNode.INDEX) { d = describe(n.a); }
      else if (n != null) { d = describe(n); }
      var msg:String = "attempt to " + what + " a " + typeName(v) + " value" + d;
      if (f == null) { return error(msg); }
      return rtError(f, n, msg);
    }

    private function describe(n:LuaNode):String {
      if (n == null) { return ""; }
      switch (n.k) {
        case LuaNode.GLOBAL: return " (global '" + n.s + "')";
        case LuaNode.LOCAL: return " (local '" + n.s + "')";
        case LuaNode.UPVAL: return " (upvalue '" + n.s + "')";
        case LuaNode.INDEX: return n.b.k == LuaNode.STR ? " (field '" + n.b.s + "')" : "";
        case LuaNode.METHOD: return " (method '" + n.s + "')";
        case LuaNode.STR: return "";
        default: return "";
      }
    }

    private function toNum(v:*):* {
      if (v is Number) { return v; }
      if (v is String) {
        var n:Number = LuaStr.parse(v);
        if (n != n) { return null; }
        return n;
      }
      return null;
    }

    public function arith(op:int, a:*, b:*, f:LuaFrame, n:LuaNode):* {
      var x:* = toNum(a);
      var y:* = toNum(b);
      if (x != null && y != null) {
        var p:Number = x;
        var q:Number = y;
        switch (op) {
          case LuaNode.ADD: return p + q;
          case LuaNode.SUB: return p - q;
          case LuaNode.MUL: return p * q;
          case LuaNode.DIV: return p / q;
          case LuaNode.MOD:
            if (q == Infinity) { return p >= 0 ? p : (p == -Infinity ? NaN : q); }
            if (q == -Infinity) { return p <= 0 ? p : (p == Infinity ? NaN : q); }
            return p - Math.floor(p / q) * q;
          case LuaNode.POW: return Math.pow(p, q);
          case LuaNode.IDIV: return Math.floor(p / q);
        }
      }
      var h:* = meta(a, ARITH[op]);
      if (h == null) { h = meta(b, ARITH[op]); }
      if (h != null) { return first(call(h, [a, b])); }
      var bad:LuaNode = null;
      var badv:* = a;
      if (x == null) { bad = n == null ? null : n.a; } else { bad = n == null ? null : n.b; badv = b; }
      var what:String = (badv is String) ? "perform arithmetic on" : "perform arithmetic on";
      throw describeValue(f, n, "attempt to " + what + " a " + typeName(badv) + " value", bad);
    }

    private function describeValue(f:LuaFrame, n:LuaNode, msg:String, operand:LuaNode):LuaError {
      var full:String = msg + describe(operand);
      if (f == null || n == null) { return error(full); }
      return rtError(f, n, full);
    }

    private function toInt(v:*, f:LuaFrame, n:LuaNode):Number {
      var x:* = toNum(v);
      if (x == null) { return NaN; }
      var d:Number = x;
      if (d != Math.floor(d) || d == Infinity || d == -Infinity) { throw rtError(f, n, "number has no integer representation"); }
      return d;
    }

    private function bitop(op:int, a:Number, b:Number):Number {
      var two32:Number = 4294967296;
      var ah:Number = Math.floor(a / two32);
      var al:Number = a - ah * two32;
      var bh:Number = Math.floor(b / two32);
      var bl:Number = b - bh * two32;
      var hi:int;
      var lo:int;
      switch (op) {
        case LuaNode.BAND: hi = int(ah) & int(bh); lo = int(al) & int(bl); break;
        case LuaNode.BOR: hi = int(ah) | int(bh); lo = int(al) | int(bl); break;
        default: hi = int(ah) ^ int(bh); lo = int(al) ^ int(bl); break;
      }
      return hi * two32 + uint(lo);
    }

    public function bits(op:int, a:*, b:*, f:LuaFrame, n:LuaNode):* {
      var x:* = toNum(a);
      var y:* = toNum(b);
      if (x == null || y == null) {
        var h:* = meta(a, BITS[op - LuaNode.BAND + 1]);
        if (h == null) { h = meta(b, BITS[op - LuaNode.BAND + 1]); }
        if (h != null) { return first(call(h, [a, b])); }
        var badv:* = x == null ? a : b;
        throw describeValue(f, n, "attempt to perform bitwise operation on a " + typeName(badv) + " value", x == null ? n.a : n.b);
      }
      var p:Number = toInt(x, f, n);
      var q:Number = toInt(y, f, n);
      if (op == LuaNode.SHL) { return q >= 0 ? Math.floor(p * Math.pow(2, q)) : Math.floor(p / Math.pow(2, -q)); }
      if (op == LuaNode.SHR) { return q >= 0 ? Math.floor(p / Math.pow(2, q)) : Math.floor(p * Math.pow(2, -q)); }
      return bitop(op, p, q);
    }

    public function concat(a:*, b:*, f:LuaFrame, n:LuaNode):* {
      if ((a is String || a is Number) && (b is String || b is Number)) { return tostr(a) + tostr(b); }
      var h:* = meta(a, "__concat");
      if (h == null) { h = meta(b, "__concat"); }
      if (h != null) { return first(call(h, [a, b])); }
      var badv:* = (a is String || a is Number) ? b : a;
      throw describeValue(f, n, "attempt to concatenate a " + typeName(badv) + " value", (a is String || a is Number) ? n.b : n.a);
    }

    public function eq(a:*, b:*):Boolean {
      if (a === b) { return true; }
      if (a is Number && b is Number) { var p:Number = a; var q:Number = b; return p == q; }
      if (a is LuaTable && b is LuaTable) {
        var h:* = meta(a, "__eq");
        if (h == null) { h = meta(b, "__eq"); }
        if (h != null) { return truthy(first(call(h, [a, b]))); }
      }
      return false;
    }

    public function lt(a:*, b:*, f:LuaFrame, n:LuaNode):Boolean {
      if (a is Number && b is Number) { var p:Number = a; var q:Number = b; return p < q; }
      if (a is String && b is String) { var s:String = a; var t:String = b; return s < t; }
      var h:* = meta(a, "__lt");
      if (h == null) { h = meta(b, "__lt"); }
      if (h != null) { return truthy(first(call(h, [a, b]))); }
      throw compareError(a, b, f, n);
    }

    public function le(a:*, b:*, f:LuaFrame, n:LuaNode):Boolean {
      if (a is Number && b is Number) { var p:Number = a; var q:Number = b; return p <= q; }
      if (a is String && b is String) { var s:String = a; var t:String = b; return s <= t; }
      var h:* = meta(a, "__le");
      if (h == null) { h = meta(b, "__le"); }
      if (h != null) { return truthy(first(call(h, [a, b]))); }
      throw compareError(a, b, f, n);
    }

    private function compareError(a:*, b:*, f:LuaFrame, n:LuaNode):LuaError {
      var ta:String = typeName(a);
      var tb:String = typeName(b);
      var msg:String = ta == tb ? "attempt to compare two " + ta + " values" : "attempt to compare " + ta + " with " + tb;
      return f == null ? error(msg) : rtError(f, n, msg);
    }

    public function len(v:*, f:LuaFrame, n:LuaNode):* {
      if (v is String) { var s:String = v; return s.length; }
      var h:* = meta(v, "__len");
      if (h != null) { return first(call(h, [v])); }
      if (v is LuaTable) { var t:LuaTable = v; return t.length; }
      throw describeValue(f, n, "attempt to get length of a " + typeName(v) + " value", n == null ? null : n.a);
    }

    private function evalBin(n:LuaNode, f:LuaFrame):* {
      var a:* = ev(n.a, f);
      var b:* = ev(n.b, f);
      switch (int(n.n)) {
        case LuaNode.ADD:
          if (a is Number && b is Number) { var x1:Number = a; var y1:Number = b; return x1 + y1; }
          return arith(LuaNode.ADD, a, b, f, n);
        case LuaNode.SUB:
          if (a is Number && b is Number) { var x2:Number = a; var y2:Number = b; return x2 - y2; }
          return arith(LuaNode.SUB, a, b, f, n);
        case LuaNode.MUL:
          if (a is Number && b is Number) { var x3:Number = a; var y3:Number = b; return x3 * y3; }
          return arith(LuaNode.MUL, a, b, f, n);
        case LuaNode.DIV:
        case LuaNode.MOD:
        case LuaNode.POW:
        case LuaNode.IDIV:
          return arith(int(n.n), a, b, f, n);
        case LuaNode.CONCAT: return concat(a, b, f, n);
        case LuaNode.EQ: return eq(a, b);
        case LuaNode.NE: return !eq(a, b);
        case LuaNode.LT: return lt(a, b, f, n);
        case LuaNode.LE: return le(a, b, f, n);
        case LuaNode.GT: return lt(b, a, f, n);
        case LuaNode.GE: return le(b, a, f, n);
        default: return bits(int(n.n), a, b, f, n);
      }
    }

    public function ev(n:LuaNode, f:LuaFrame):* {
      switch (n.k) {
        case LuaNode.NIL: return null;
        case LuaNode.TRUE: return true;
        case LuaNode.FALSE: return false;
        case LuaNode.NUM: return n.n;
        case LuaNode.STR: return n.s;
        case LuaNode.LOCAL: return LuaCell(f.regs[int(n.n)]).v;
        case LuaNode.UPVAL: return LuaCell(f.fn.ups[int(n.n)]).v;
        case LuaNode.GLOBAL: return index(globals, n.s, f, n);
        case LuaNode.INDEX: return index(ev(n.a, f), ev(n.b, f), f, n);
        case LuaNode.BIN: return evalBin(n, f);
        case LuaNode.AND: {
          var l1:* = ev(n.a, f);
          return truthy(l1) ? ev(n.b, f) : l1;
        }
        case LuaNode.OR: {
          var l2:* = ev(n.a, f);
          return truthy(l2) ? l2 : ev(n.b, f);
        }
        case LuaNode.NOT: return !truthy(ev(n.a, f));
        case LuaNode.NEG: {
          var v:* = ev(n.a, f);
          if (v is Number) { var d:Number = v; return -d; }
          var c:* = toNum(v);
          if (c != null) { var d2:Number = c; return -d2; }
          var h:* = meta(v, "__unm");
          if (h != null) { return first(call(h, [v, v])); }
          throw describeValue(f, n, "attempt to perform arithmetic on a " + typeName(v) + " value", n.a);
        }
        case LuaNode.LEN: return len(ev(n.a, f), f, n);
        case LuaNode.BNOT: {
          var bv:* = ev(n.a, f);
          var bn:* = toNum(bv);
          if (bn == null) {
            var bh:* = meta(bv, "__bnot");
            if (bh != null) { return first(call(bh, [bv, bv])); }
            throw describeValue(f, n, "attempt to perform bitwise operation on a " + typeName(bv) + " value", n.a);
          }
          return -toInt(bn, f, n) - 1;
        }
        case LuaNode.FUNC: return closure(n, f);
        case LuaNode.TABLE: return table(n, f);
        case LuaNode.PAREN: return ev(n.a, f);
        case LuaNode.VARARG: return f.varargs.length > 0 ? f.varargs[0] : null;
        case LuaNode.CALL:
        case LuaNode.METHOD: {
          var r:Array = evCall(n, f);
          return r.length > 0 ? r[0] : null;
        }
      }
      throw error("bad node " + n.k);
    }

    private function closure(n:LuaNode, f:LuaFrame):LuaFunction {
      var p:LuaProto = LuaProto(n.v);
      var ups:Array = new Array();
      for (var i:int = 0; i < p.upIndex.length; i++) {
        ups.push(p.upFromLocal[i] ? f.regs[p.upIndex[i]] : f.fn.ups[p.upIndex[i]]);
      }
      return new LuaFunction(p, ups);
    }

    private function table(n:LuaNode, f:LuaFrame):LuaTable {
      var t:LuaTable = new LuaTable();
      var items:Array = n.x;
      var pos:int = 1;
      for (var i:int = 0; i < items.length; i++) {
        var it:LuaNode = items[i];
        if (it.k == LuaNode.PAIR) {
          var key:* = ev(it.a, f);
          if (key == null) { throw rtError(f, it, "table index is nil"); }
          setIndex(t, key, ev(it.b, f), f, it);
        } else if (i == items.length - 1 && isMulti(it.a)) {
          var rest:Array = evMulti(it.a, f);
          for (var j:int = 0; j < rest.length; j++) { t.set(pos++, rest[j]); }
        } else {
          t.set(pos++, ev(it.a, f));
        }
      }
      return t;
    }

    private function isMulti(n:LuaNode):Boolean {
      return n.k == LuaNode.CALL || n.k == LuaNode.METHOD || n.k == LuaNode.VARARG;
    }

    public function evMulti(n:LuaNode, f:LuaFrame):Array {
      if (n.k == LuaNode.CALL || n.k == LuaNode.METHOD) { return evCall(n, f); }
      if (n.k == LuaNode.VARARG) { return f.varargs; }
      return [ev(n, f)];
    }

    private function evList(list:Array, f:LuaFrame):Array {
      var n:int = list.length;
      if (n == 0) { return EMPTY; }
      var out:Array = new Array();
      for (var i:int = 0; i < n - 1; i++) { out.push(ev(list[i], f)); }
      var last:LuaNode = list[n - 1];
      if (isMulti(last)) {
        var rest:Array = evMulti(last, f);
        for (var j:int = 0; j < rest.length; j++) { out.push(rest[j]); }
      } else {
        out.push(ev(last, f));
      }
      return out;
    }

    private function evCall(n:LuaNode, f:LuaFrame):Array {
      var fn:*;
      var args:Array;
      if (n.k == LuaNode.METHOD) {
        var obj:* = ev(n.a, f);
        fn = index(obj, n.s, f, n);
        args = [obj].concat(evList(n.x, f));
      } else {
        fn = ev(n.a, f);
        args = evList(n.x, f);
      }
      if (!(fn is LuaFunction || fn is Function) && meta(fn, "__call") == null) {
        throw describeValue(f, n, "attempt to call a " + typeName(fn) + " value", n.k == LuaNode.METHOD ? n : n.a);
      }
      line = n.line;
      chunk = f.fn.proto.chunk;
      return call(fn, args);
    }

    private function assign(t:LuaNode, v:*, f:LuaFrame):void {
      switch (t.k) {
        case LuaNode.LOCAL: LuaCell(f.regs[int(t.n)]).v = v; return;
        case LuaNode.UPVAL: LuaCell(f.fn.ups[int(t.n)]).v = v; return;
        case LuaNode.GLOBAL: setIndex(globals, t.s, v, f, t); return;
        default: return;
      }
    }

    public function exec(body:Array, f:LuaFrame):int {
      var count:int = body.length;
      for (var i:int = 0; i < count; i++) {
        var n:LuaNode = body[i];
        var st:int = 0;
        switch (n.k) {
          case LuaNode.S_CALL: evCall(n.a, f); break;
          case LuaNode.S_LOCAL: execLocal(n, f); break;
          case LuaNode.S_ASSIGN: execAssign(n, f); break;
          case LuaNode.S_IF: st = execIf(n, f); break;
          case LuaNode.S_WHILE: st = execWhile(n, f); break;
          case LuaNode.S_REPEAT: st = execRepeat(n, f); break;
          case LuaNode.S_FORNUM: st = forNum(n, f); break;
          case LuaNode.S_FORIN: st = forIn(n, f); break;
          case LuaNode.S_DO: st = exec(n.x, f); break;
          case LuaNode.S_LOCALFUNC: execLocalFunc(n, f); break;
          case LuaNode.S_RETURN: ret = evList(n.x, f); return 2;
          case LuaNode.S_BREAK: return 1;
        }
        if (st != 0) { return st; }
      }
      return 0;
    }

    private function execLocal(n:LuaNode, f:LuaFrame):void {
      var xs:Array = n.x;
      var vals:Array = evList(n.y, f);
      for (var j:int = 0; j < xs.length; j++) {
        var cell:LuaCell = new LuaCell();
        cell.v = j < vals.length ? vals[j] : null;
        f.regs[xs[j]] = cell;
      }
    }

    private function execLocalFunc(n:LuaNode, f:LuaFrame):void {
      var cell:LuaCell = new LuaCell();
      f.regs[int(n.n)] = cell;
      cell.v = closure(n.a, f);
    }

    private function execAssign(n:LuaNode, f:LuaFrame):void {
      var targets:Array = n.x;
      if (targets.length == 1 && n.y.length == 1) {
        var t0:LuaNode = targets[0];
        if (t0.k == LuaNode.INDEX) {
          var o:* = ev(t0.a, f);
          var k:* = ev(t0.b, f);
          setIndex(o, k, ev(n.y[0], f), f, t0);
        } else {
          assign(t0, ev(n.y[0], f), f);
        }
        return;
      }
      var objs:Array = new Array();
      var keys:Array = new Array();
      for (var a:int = 0; a < targets.length; a++) {
        var tg:LuaNode = targets[a];
        if (tg.k == LuaNode.INDEX) { objs.push(ev(tg.a, f)); keys.push(ev(tg.b, f)); } else { objs.push(null); keys.push(null); }
      }
      var rhs:Array = evList(n.y, f);
      for (var b:int = targets.length - 1; b >= 0; b--) {
        var tt:LuaNode = targets[b];
        var val:* = b < rhs.length ? rhs[b] : null;
        if (tt.k == LuaNode.INDEX) { setIndex(objs[b], keys[b], val, f, tt); } else { assign(tt, val, f); }
      }
    }

    private function execIf(n:LuaNode, f:LuaFrame):int {
      var conds:Array = n.x;
      for (var c:int = 0; c < conds.length; c++) {
        if (truthy(ev(conds[c], f))) { return exec(n.z[c], f); }
      }
      if (n.y != null) { return exec(n.y, f); }
      return 0;
    }

    private function execWhile(n:LuaNode, f:LuaFrame):int {
      while (truthy(ev(n.a, f))) {
        var st:int = exec(n.x, f);
        if (st == 1) { break; }
        if (st == 2) { return 2; }
      }
      return 0;
    }

    private function execRepeat(n:LuaNode, f:LuaFrame):int {
      for (;;) {
        var st:int = exec(n.x, f);
        if (st == 1) { break; }
        if (st == 2) { return 2; }
        if (truthy(ev(n.a, f))) { break; }
      }
      return 0;
    }

    private function forNum(n:LuaNode, f:LuaFrame):int {
      var a:* = toNum(ev(n.a, f));
      var b:* = toNum(ev(n.b, f));
      var c:* = n.c == null ? 1 : toNum(ev(n.c, f));
      if (a == null) { throw rtError(f, n, "'for' initial value must be a number"); }
      if (b == null) { throw rtError(f, n, "'for' limit must be a number"); }
      if (c == null) { throw rtError(f, n, "'for' step must be a number"); }
      var i:Number = a;
      var limit:Number = b;
      var step:Number = c;
      if (step == 0) { throw rtError(f, n, "'for' step is zero"); }
      var slot:int = int(n.n);
      while (step > 0 ? i <= limit : i >= limit) {
        var cell:LuaCell = new LuaCell();
        cell.v = i;
        f.regs[slot] = cell;
        var st:int = exec(n.x, f);
        if (st == 1) { break; }
        if (st == 2) { return 2; }
        i += step;
      }
      return 0;
    }

    private function forIn(n:LuaNode, f:LuaFrame):int {
      var init:Array = evList(n.y, f);
      var fn:* = init.length > 0 ? init[0] : null;
      var state:* = init.length > 1 ? init[1] : null;
      var ctl:* = init.length > 2 ? init[2] : null;
      var slots:Array = n.z;
      if (!(fn is LuaFunction || fn is Function) && meta(fn, "__call") == null) {
        throw rtError(f, n, "attempt to call a " + typeName(fn) + " value");
      }
      for (;;) {
        line = n.line;
        chunk = f.fn.proto.chunk;
        var res:Array = call(fn, [state, ctl]);
        var v1:* = res.length > 0 ? res[0] : null;
        if (v1 == null) { break; }
        ctl = v1;
        for (var i:int = 0; i < slots.length; i++) {
          var cell:LuaCell = new LuaCell();
          cell.v = i < res.length ? res[i] : null;
          f.regs[slots[i]] = cell;
        }
        var st:int = exec(n.x, f);
        if (st == 1) { break; }
        if (st == 2) { return 2; }
      }
      return 0;
    }
  }
}
