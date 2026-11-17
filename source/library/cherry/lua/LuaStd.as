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
  /** The standard library: the base functions and the `string`, `table`, `math` and `os` tables (no `io`, no `coroutine`, no `debug`). */
  internal class LuaStd {
    public static function install(vm:LuaVM):void {
      var g:LuaTable = vm.globals;
      g.set("_G", g);
      g.set("_VERSION", "Lua 5.3");
      base(vm, g);
      var s:LuaTable = new LuaTable();
      LuaStrLib.install(vm, s);
      g.set("string", s);
      var sm:LuaTable = new LuaTable();
      sm.set("__index", s);
      vm.strMeta = sm;
      var t:LuaTable = new LuaTable();
      table(vm, t);
      g.set("table", t);
      var m:LuaTable = new LuaTable();
      math(vm, m);
      g.set("math", m);
      var o:LuaTable = new LuaTable();
      os(o);
      g.set("os", o);
    }

    public static function def(t:LuaTable, name:String, fn:Function):void { t.set(name, fn); }

    public static function argError(vm:LuaVM, i:int, fname:String, msg:String):LuaError {
      return vm.error("bad argument #" + (i + 1) + " to '" + fname + "' (" + msg + ")");
    }

    private static function got(a:Array, i:int):String { return i < a.length ? LuaVM.typeName(a[i]) : "no value"; }

    public static function num(vm:LuaVM, a:Array, i:int, fname:String):Number {
      var v:* = i < a.length ? a[i] : null;
      if (v is Number) { var n:Number = v; return n; }
      if (v is String) {
        var p:Number = LuaStr.parse(v);
        if (p == p) { return p; }
      }
      throw argError(vm, i, fname, "number expected, got " + got(a, i));
    }

    public static function int_(vm:LuaVM, a:Array, i:int, fname:String):Number {
      var n:Number = num(vm, a, i, fname);
      if (n != Math.floor(n) || n == Infinity || n == -Infinity) { throw argError(vm, i, fname, "number has no integer representation"); }
      return n;
    }

    public static function optInt(vm:LuaVM, a:Array, i:int, fname:String, def:Number):Number {
      if (i >= a.length || a[i] == null) { return def; }
      return int_(vm, a, i, fname);
    }

    public static function str(vm:LuaVM, a:Array, i:int, fname:String):String {
      var v:* = i < a.length ? a[i] : null;
      if (v is String) { var s:String = v; return s; }
      if (v is Number) { return vm.tostr(v); }
      throw argError(vm, i, fname, "string expected, got " + got(a, i));
    }

    public static function tbl(vm:LuaVM, a:Array, i:int, fname:String):LuaTable {
      var v:* = i < a.length ? a[i] : null;
      if (v is LuaTable) { var t:LuaTable = v; return t; }
      throw argError(vm, i, fname, "table expected, got " + got(a, i));
    }

    private static function any(vm:LuaVM, a:Array, i:int, fname:String):* {
      if (i >= a.length) { throw argError(vm, i, fname, "value expected"); }
      return a[i];
    }

    private static function base(vm:LuaVM, g:LuaTable):void {
      def(g, "print", function(a:Array):* {
        var s:String = "";
        for (var i:int = 0; i < a.length; i++) { s += (i > 0 ? "\t" : "") + vm.tostr(a[i]); }
        trace(s);
        return null;
      });
      def(g, "type", function(a:Array):* {
        any(vm, a, 0, "type");
        return LuaVM.typeName(a[0]);
      });
      def(g, "tostring", function(a:Array):* { return vm.tostr(any(vm, a, 0, "tostring")); });
      def(g, "tonumber", function(a:Array):* {
        var v:* = any(vm, a, 0, "tonumber");
        if (a.length < 2 || a[1] == null) {
          if (v is Number) { return v; }
          if (v is String) {
            var n:Number = LuaStr.parse(v);
            if (n != n) { return null; }
            return n;
          }
          return null;
        }
        var base:int = int_(vm, a, 1, "tonumber");
        if (base < 2 || base > 36) { throw argError(vm, 1, "tonumber", "base out of range"); }
        if (!(v is String)) { throw argError(vm, 0, "tonumber", "string expected, got " + got(a, 0)); }
        var s:String = LuaStr.trim(v);
        var neg:Boolean = false;
        var p:int = 0;
        if (s.length > 0 && s.charCodeAt(0) == 45) { neg = true; p = 1; }
        if (p >= s.length) { return null; }
        var r:Number = 0;
        for (; p < s.length; p++) {
          var d:int = LuaStr.digit(s.charCodeAt(p));
          if (d < 0 || d >= base) { return null; }
          r = r * base + d;
        }
        return neg ? -r : r;
      });
      def(g, "next", function(a:Array):* {
        var r:Array = tbl(vm, a, 0, "next").next(a.length > 1 ? a[1] : null);
        return r == null ? [null] : r;
      });
      var nextFn:Function = g.get("next");
      def(g, "pairs", function(a:Array):* {
        var v:* = any(vm, a, 0, "pairs");
        var h:* = vm.meta(v, "__pairs");
        if (h != null) {
          var r:Array = vm.call(h, [v]);
          return [r.length > 0 ? r[0] : null, r.length > 1 ? r[1] : null, r.length > 2 ? r[2] : null];
        }
        tbl(vm, a, 0, "pairs");
        return [nextFn, v, null];
      });
      var inext:Function = function(a:Array):* {
        var i:Number = Number(a[1]) + 1;
        var v:* = vm.index(a[0], i, null, null);
        return v == null ? [null] : [i, v];
      };
      def(g, "ipairs", function(a:Array):* {
        any(vm, a, 0, "ipairs");
        return [inext, a[0], 0];
      });
      def(g, "select", function(a:Array):* {
        var n:* = any(vm, a, 0, "select");
        if (n == "#") { return a.length - 1; }
        var i:Number = int_(vm, a, 0, "select");
        if (i < 0) { i = a.length + i; if (i < 1) { throw argError(vm, 0, "select", "index out of range"); } }
        else if (i == 0) { throw argError(vm, 0, "select", "index out of range"); }
        return a.slice(int(i));
      });
      def(g, "rawget", function(a:Array):* { return tbl(vm, a, 0, "rawget").get(any(vm, a, 1, "rawget")); });
      def(g, "rawset", function(a:Array):* {
        tbl(vm, a, 0, "rawset").set(any(vm, a, 1, "rawset"), any(vm, a, 2, "rawset"));
        return a[0];
      });
      def(g, "rawequal", function(a:Array):* {
        var x:* = any(vm, a, 0, "rawequal");
        var y:* = any(vm, a, 1, "rawequal");
        if (x is Number && y is Number) { var p:Number = x; var q:Number = y; return p == q; }
        return x === y;
      });
      def(g, "rawlen", function(a:Array):* {
        var v:* = any(vm, a, 0, "rawlen");
        if (v is String) { var s:String = v; return s.length; }
        return tbl(vm, a, 0, "rawlen").length;
      });
      def(g, "setmetatable", function(a:Array):* {
        var t:LuaTable = tbl(vm, a, 0, "setmetatable");
        var m:* = any(vm, a, 1, "setmetatable");
        if (m != null && !(m is LuaTable)) { throw argError(vm, 1, "setmetatable", "nil or table expected"); }
        if (t.meta != null && t.meta.get("__metatable") != null) { throw vm.error("cannot change a protected metatable"); }
        t.meta = m;
        return t;
      });
      def(g, "getmetatable", function(a:Array):* {
        var v:* = any(vm, a, 0, "getmetatable");
        var m:LuaTable = v is LuaTable ? LuaTable(v).meta : (v is String ? vm.strMeta : null);
        if (m == null) { return null; }
        var p:* = m.get("__metatable");
        return p != null ? p : m;
      });
      def(g, "assert", function(a:Array):* {
        var v:* = any(vm, a, 0, "assert");
        if (LuaVM.truthy(v)) { return a; }
        if (a.length > 1) { throw new LuaError(a[1]); }
        throw new LuaError("assertion failed!");
      });
      def(g, "error", function(a:Array):* {
        var v:* = a.length > 0 ? a[0] : null;
        var level:Number = optInt(vm, a, 1, "error", 1);
        if (v is String && level > 0) { v = vm.chunk + ":" + vm.line + ": " + v; }
        throw new LuaError(v);
      });
      def(g, "pcall", function(a:Array):* {
        var f:* = any(vm, a, 0, "pcall");
        var d:int = vm.callDepth;
        try {
          return [true].concat(vm.call(f, a.slice(1)));
        } catch (e:LuaError) {
          vm.callDepth = d;
          return [false, e.value];
        } catch (e2:Error) {
          vm.callDepth = d;
          return [false, e2.message];
        }
        return null;
      });
      def(g, "xpcall", function(a:Array):* {
        var f:* = any(vm, a, 0, "xpcall");
        var h:* = any(vm, a, 1, "xpcall");
        var d:int = vm.callDepth;
        try {
          return [true].concat(vm.call(f, a.slice(2)));
        } catch (e:LuaError) {
          vm.callDepth = d;
          return [false].concat(vm.call(h, [e.value]));
        } catch (e2:Error) {
          vm.callDepth = d;
          return [false].concat(vm.call(h, [e2.message]));
        }
        return null;
      });
      def(g, "collectgarbage", function(a:Array):* { return 0; });
      def(g, "load", function(a:Array):* {
        var chunk:* = any(vm, a, 0, "load");
        var src:String = "";
        if (chunk is String) { src = chunk; }
        else {
          for (;;) {
            var piece:* = LuaVM.first(vm.call(chunk, []));
            if (piece == null || piece == "") { break; }
            src += piece;
          }
        }
        var name:String = a.length > 1 && a[1] is String ? a[1] : src;
        if (a.length < 2 || !(a[1] is String)) {
          var nl:int = name.indexOf("\n");
          name = "[string \"" + (nl >= 0 ? name.substr(0, nl) + "..." : name) + "\"]";
        } else if (name.charCodeAt(0) == 61 || name.charCodeAt(0) == 64) { name = name.substr(1); }
        try { return vm.parse(src, name); } catch (e:LuaError) { return [null, e.value]; }
        return null;
      });
    }

    private static function table(vm:LuaVM, t:LuaTable):void {
      def(t, "insert", function(a:Array):* {
        var tb:LuaTable = tbl(vm, a, 0, "insert");
        var n:int = tb.length;
        if (a.length == 2) { tb.set(n + 1, a[1]); return null; }
        if (a.length != 3) { throw vm.error("wrong number of arguments to 'insert'"); }
        var pos:Number = int_(vm, a, 1, "insert");
        if (pos < 1 || pos > n + 1) { throw argError(vm, 1, "insert", "position out of bounds"); }
        for (var i:int = n; i >= pos; i--) { tb.set(i + 1, tb.get(i)); }
        tb.set(pos, a[2]);
        return null;
      });
      def(t, "remove", function(a:Array):* {
        var tb:LuaTable = tbl(vm, a, 0, "remove");
        var n:int = tb.length;
        var pos:Number = optInt(vm, a, 1, "remove", n);
        if (a.length > 1 && n + 1 != pos && (pos < 1 || pos > n + 1) && !(n == 0 && pos == 0)) { throw argError(vm, 1, "remove", "position out of bounds"); }
        var v:* = tb.get(pos);
        for (var i:int = pos; i < n; i++) { tb.set(i, tb.get(i + 1)); }
        if (pos <= n) { tb.set(n, null); }
        return v;
      });
      def(t, "concat", function(a:Array):* {
        var tb:LuaTable = tbl(vm, a, 0, "concat");
        var sep:String = a.length > 1 && a[1] != null ? str(vm, a, 1, "concat") : "";
        var i:Number = optInt(vm, a, 2, "concat", 1);
        var j:Number = optInt(vm, a, 3, "concat", tb.length);
        var out:Array = new Array();
        for (var k:Number = i; k <= j; k++) {
          var v:* = tb.get(k);
          if (!(v is String || v is Number)) { throw vm.error("invalid value (at index " + k + ") in table for 'concat'"); }
          out.push(vm.tostr(v));
        }
        return out.join(sep);
      });
      var unpack:Function = function(a:Array):* {
        var tb:LuaTable = tbl(vm, a, 0, "unpack");
        var i:Number = optInt(vm, a, 1, "unpack", 1);
        var j:Number = optInt(vm, a, 2, "unpack", tb.length);
        if (j - i >= 1000000) { throw vm.error("too many results to unpack"); }
        var out:Array = new Array();
        for (var k:Number = i; k <= j; k++) { out.push(tb.get(k)); }
        return out;
      };
      def(t, "unpack", unpack);
      vm.globals.set("unpack", unpack);
      def(t, "pack", function(a:Array):* {
        var tb:LuaTable = LuaTable.fromArray(a);
        tb.set("n", a.length);
        return tb;
      });
      def(t, "sort", function(a:Array):* {
        var tb:LuaTable = tbl(vm, a, 0, "sort");
        var cmp:* = a.length > 1 ? a[1] : null;
        var items:Array = tb.toArray();
        var less:Function = function(x:*, y:*):Boolean {
          if (cmp != null) { return LuaVM.truthy(LuaVM.first(vm.call(cmp, [x, y]))); }
          return vm.lt(x, y, null, null);
        };
        var sorted:Array = mergeSort(items, less);
        for (var i:int = 0; i < sorted.length; i++) { tb.set(i + 1, sorted[i]); }
        return null;
      });
      def(t, "move", function(a:Array):* {
        var a1:LuaTable = tbl(vm, a, 0, "move");
        var f:Number = int_(vm, a, 1, "move");
        var e:Number = int_(vm, a, 2, "move");
        var d:Number = int_(vm, a, 3, "move");
        var a2:LuaTable = a.length > 4 && a[4] != null ? tbl(vm, a, 4, "move") : a1;
        if (e >= f) {
          var i:Number;
          if (d > e || d <= f || a1 != a2) { for (i = 0; i <= e - f; i++) { a2.set(d + i, a1.get(f + i)); } }
          else { for (i = e - f; i >= 0; i--) { a2.set(d + i, a1.get(f + i)); } }
        }
        return a2;
      });
    }

    private static function mergeSort(items:Array, less:Function):Array {
      var n:int = items.length;
      if (n < 2) { return items; }
      var mid:int = n >> 1;
      var left:Array = mergeSort(items.slice(0, mid), less);
      var right:Array = mergeSort(items.slice(mid), less);
      var out:Array = new Array();
      var i:int = 0;
      var j:int = 0;
      while (i < left.length && j < right.length) {
        if (less(right[j], left[i])) { out.push(right[j++]); } else { out.push(left[i++]); }
      }
      while (i < left.length) { out.push(left[i++]); }
      while (j < right.length) { out.push(right[j++]); }
      return out;
    }

    private static function math(vm:LuaVM, m:LuaTable):void {
      m.set("pi", Math.PI);
      m.set("huge", Infinity);
      m.set("maxinteger", 9223372036854775807);
      m.set("mininteger", -9223372036854775808);
      def(m, "abs", function(a:Array):* { return Math.abs(num(vm, a, 0, "abs")); });
      def(m, "ceil", function(a:Array):* { return Math.ceil(num(vm, a, 0, "ceil")); });
      def(m, "floor", function(a:Array):* { return Math.floor(num(vm, a, 0, "floor")); });
      def(m, "sqrt", function(a:Array):* { return Math.sqrt(num(vm, a, 0, "sqrt")); });
      def(m, "sin", function(a:Array):* { return Math.sin(num(vm, a, 0, "sin")); });
      def(m, "cos", function(a:Array):* { return Math.cos(num(vm, a, 0, "cos")); });
      def(m, "tan", function(a:Array):* { return Math.tan(num(vm, a, 0, "tan")); });
      def(m, "asin", function(a:Array):* { return Math.asin(num(vm, a, 0, "asin")); });
      def(m, "acos", function(a:Array):* { return Math.acos(num(vm, a, 0, "acos")); });
      def(m, "atan", function(a:Array):* {
        var y:Number = num(vm, a, 0, "atan");
        var x:Number = a.length > 1 ? num(vm, a, 1, "atan") : 1;
        return Math.atan2(y, x);
      });
      def(m, "exp", function(a:Array):* { return Math.exp(num(vm, a, 0, "exp")); });
      def(m, "log", function(a:Array):* {
        var x:Number = num(vm, a, 0, "log");
        if (a.length < 2 || a[1] == null) { return Math.log(x); }
        var b:Number = num(vm, a, 1, "log");
        if (b == 2) { return Math.log(x) / Math.LN2; }
        if (b == 10) { return Math.log(x) / Math.LN10; }
        return Math.log(x) / Math.log(b);
      });
      def(m, "pow", function(a:Array):* { return Math.pow(num(vm, a, 0, "pow"), num(vm, a, 1, "pow")); });
      def(m, "fmod", function(a:Array):* {
        var x:Number = num(vm, a, 0, "fmod");
        var y:Number = num(vm, a, 1, "fmod");
        if (y == 0) { throw argError(vm, 1, "fmod", "zero"); }
        return x - (x / y < 0 ? Math.ceil(x / y) : Math.floor(x / y)) * y;
      });
      def(m, "modf", function(a:Array):* {
        var x:Number = num(vm, a, 0, "modf");
        var ip:Number = x >= 0 ? Math.floor(x) : Math.ceil(x);
        return [ip, x == ip ? 0 : x - ip];
      });
      def(m, "max", function(a:Array):* {
        var r:Number = num(vm, a, 0, "max");
        for (var i:int = 1; i < a.length; i++) { var v:Number = num(vm, a, i, "max"); if (v > r) { r = v; } }
        return r;
      });
      def(m, "min", function(a:Array):* {
        var r:Number = num(vm, a, 0, "min");
        for (var i:int = 1; i < a.length; i++) { var v:Number = num(vm, a, i, "min"); if (v < r) { r = v; } }
        return r;
      });
      def(m, "tointeger", function(a:Array):* {
        var v:* = any(vm, a, 0, "tointeger");
        if (v is String) { v = LuaStr.parse(v); }
        if (v is Number) {
          var n:Number = v;
          if (n == Math.floor(n)) { return n; }
        }
        return null;
      });
      def(m, "type", function(a:Array):* {
        var v:* = any(vm, a, 0, "type");
        if (!(v is Number)) { return null; }
        var n:Number = v;
        return n == Math.floor(n) ? "integer" : "float";
      });
      def(m, "random", function(a:Array):* {
        if (a.length == 0) { return Math.random(); }
        var lo:Number = 1;
        var hi:Number;
        if (a.length == 1) { hi = int_(vm, a, 0, "random"); }
        else { lo = int_(vm, a, 0, "random"); hi = int_(vm, a, 1, "random"); }
        if (lo > hi) { throw argError(vm, a.length == 1 ? 0 : 1, "random", "interval is empty"); }
        return lo + Math.floor(Math.random() * (hi - lo + 1));
      });
      def(m, "randomseed", function(a:Array):* { return null; });
    }

    private static function os(o:LuaTable):void {
      def(o, "time", function(a:Array):* { return Math.floor(new Date().getTime() / 1000); });
      def(o, "clock", function(a:Array):* { return getTimer() / 1000; });
    }
  }
}
