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
  /** The `string` table: byte strings, Lua patterns and string.format. */
  internal class LuaStrLib {
    private static function posrelat(pos:Number, len:int):Number {
      if (pos >= 0) { return pos; }
      if (-pos > len) { return 0; }
      return len + pos + 1;
    }

    public static function install(vm:LuaVM, s:LuaTable):void {
      LuaStd.def(s, "len", function(a:Array):* { return LuaStd.str(vm, a, 0, "len").length; });
      LuaStd.def(s, "upper", function(a:Array):* { return LuaStd.str(vm, a, 0, "upper").toUpperCase(); });
      LuaStd.def(s, "lower", function(a:Array):* { return LuaStd.str(vm, a, 0, "lower").toLowerCase(); });
      LuaStd.def(s, "reverse", function(a:Array):* {
        var t:String = LuaStd.str(vm, a, 0, "reverse");
        var codes:Array = new Array();
        for (var i:int = t.length - 1; i >= 0; i--) { codes.push(t.charCodeAt(i)); }
        return LuaStr.bytes(codes);
      });
      LuaStd.def(s, "sub", function(a:Array):* {
        var t:String = LuaStd.str(vm, a, 0, "sub");
        var l:int = t.length;
        var i:Number = posrelat(LuaStd.int_(vm, a, 1, "sub"), l);
        var j:Number = posrelat(LuaStd.optInt(vm, a, 2, "sub", -1), l);
        if (i < 1) { i = 1; }
        if (j > l) { j = l; }
        return i > j ? "" : t.substring(int(i) - 1, int(j));
      });
      LuaStd.def(s, "rep", function(a:Array):* {
        var t:String = LuaStd.str(vm, a, 0, "rep");
        var n:Number = LuaStd.int_(vm, a, 1, "rep");
        var sep:String = a.length > 2 && a[2] != null ? LuaStd.str(vm, a, 2, "rep") : "";
        if (n <= 0) { return ""; }
        if ((t.length + sep.length) * n > 100000000) { throw vm.error("resulting string too large"); }
        var out:String = "";
        for (var i:int = 0; i < n; i++) { out += (i > 0 ? sep : "") + t; }
        return out;
      });
      LuaStd.def(s, "byte", function(a:Array):* {
        var t:String = LuaStd.str(vm, a, 0, "byte");
        var l:int = t.length;
        var i:Number = posrelat(LuaStd.optInt(vm, a, 1, "byte", 1), l);
        var j:Number = posrelat(LuaStd.optInt(vm, a, 2, "byte", i), l);
        if (i < 1) { i = 1; }
        if (j > l) { j = l; }
        var out:Array = new Array();
        for (var k:int = int(i); k <= j; k++) { out.push(t.charCodeAt(k - 1)); }
        return out;
      });
      LuaStd.def(s, "char", function(a:Array):* {
        var codes:Array = new Array();
        for (var i:int = 0; i < a.length; i++) {
          var c:Number = LuaStd.int_(vm, a, i, "char");
          if (c < 0 || c > 255) { throw LuaStd.argError(vm, i, "char", "value out of range"); }
          codes.push(c);
        }
        return LuaStr.bytes(codes);
      });
      LuaStd.def(s, "format", function(a:Array):* { return format(vm, a); });
      LuaStd.def(s, "find", function(a:Array):* { return find(vm, a, true); });
      LuaStd.def(s, "match", function(a:Array):* { return find(vm, a, false); });
      LuaStd.def(s, "gmatch", function(a:Array):* {
        var t:String = LuaStd.str(vm, a, 0, "gmatch");
        var p:String = LuaStd.str(vm, a, 1, "gmatch");
        var ms:LuaPattern = new LuaPattern(vm, t, p);
        var pos:int = 0;
        var last:int = -1;
        return function(x:Array):* {
          for (var s0:int = pos; s0 <= t.length; s0++) {
            var e:int = ms.matchAt(s0, 0);
            if (e != -1 && e != last) {
              pos = last = e;
              return ms.captures(s0, e, true);
            }
          }
          pos = t.length + 1;
          return [null];
        };
      });
      LuaStd.def(s, "gsub", function(a:Array):* { return gsub(vm, a); });
    }

    private static function find(vm:LuaVM, a:Array, isFind:Boolean):* {
      var fname:String = isFind ? "find" : "match";
      var t:String = LuaStd.str(vm, a, 0, fname);
      var p:String = LuaStd.str(vm, a, 1, fname);
      var l:int = t.length;
      var init:Number = posrelat(LuaStd.optInt(vm, a, 2, fname, 1), l);
      if (init < 1) { init = 1; }
      if (init > l + 1) { return [null]; }
      if (isFind && (LuaVM.truthy(a.length > 3 ? a[3] : null) || noSpecials(p))) {
        var at:int = t.indexOf(p, int(init) - 1);
        if (at < 0) { return [null]; }
        return [at + 1, at + p.length];
      }
      var ms:LuaPattern = new LuaPattern(vm, t, p);
      var anchor:Boolean = p.length > 0 && p.charCodeAt(0) == 94;
      var s1:int = int(init) - 1;
      do {
        var e:int = ms.matchAt(s1, anchor ? 1 : 0);
        if (e != -1) {
          if (isFind) { return [s1 + 1, e].concat(ms.captures(s1, e, false)); }
          return ms.captures(s1, e, true);
        }
        s1++;
      } while (s1 <= l && !anchor);
      return [null];
    }

    private static function noSpecials(p:String):Boolean {
      for (var i:int = 0; i < p.length; i++) {
        if ("^$*+?.([%-".indexOf(p.charAt(i)) >= 0) { return false; }
      }
      return true;
    }

    private static function gsub(vm:LuaVM, a:Array):* {
      var t:String = LuaStd.str(vm, a, 0, "gsub");
      var p:String = LuaStd.str(vm, a, 1, "gsub");
      var repl:* = a.length > 2 ? a[2] : null;
      if (!(repl is String || repl is Number || repl is LuaTable || repl is LuaFunction || repl is Function)) {
        throw LuaStd.argError(vm, 2, "gsub", "string/function/table expected, got " + (a.length > 2 ? LuaVM.typeName(repl) : "no value"));
      }
      var maxN:Number = LuaStd.optInt(vm, a, 3, "gsub", t.length + 1);
      var anchor:Boolean = p.length > 0 && p.charCodeAt(0) == 94;
      var ms:LuaPattern = new LuaPattern(vm, t, p);
      var out:String = "";
      var pos:int = 0;
      var last:int = -1;
      var n:int = 0;
      while (n < maxN) {
        var e:int = ms.matchAt(pos, anchor ? 1 : 0);
        if (e != -1 && e != last) {
          n++;
          out += replacement(vm, ms, repl, pos, e, t);
          pos = last = e;
        } else if (pos < t.length) {
          out += t.charAt(pos++);
        } else { break; }
        if (anchor) { break; }
      }
      if (pos < t.length) { out += t.substring(pos); }
      return [out, n];
    }

    private static function replacement(vm:LuaVM, ms:LuaPattern, repl:*, s:int, e:int, t:String):String {
      var whole:String = t.substring(s, e);
      var v:*;
      if (repl is String || repl is Number) {
        var r:String = vm.tostr(repl);
        var out:String = "";
        for (var i:int = 0; i < r.length; i++) {
          var c:int = r.charCodeAt(i);
          if (c != 37) { out += r.charAt(i); continue; }
          i++;
          var d:int = i < r.length ? r.charCodeAt(i) : 0;
          if (d == 37) { out += "%"; }
          else if (d >= 48 && d <= 57) {
            var cap:* = d == 48 ? whole : ms.capture(d - 49, s, e);
            out += vm.tostr(cap);
          } else { throw vm.error("invalid use of '%' in replacement string"); }
        }
        return out;
      }
      if (repl is LuaTable) { v = vm.index(repl, ms.capture(0, s, e), null, null); }
      else { v = LuaVM.first(vm.call(repl, ms.captures(s, e, true))); }
      if (v == null || (v is Boolean && !v)) { return whole; }
      if (!(v is String || v is Number)) { throw vm.error("invalid replacement value (a " + LuaVM.typeName(v) + ")"); }
      return vm.tostr(v);
    }

    private static function pad(s:String, width:int, left:Boolean, zero:Boolean):String {
      if (s.length >= width) { return s; }
      if (left) { return s + spaces(width - s.length); }
      if (zero) {
        var sign:String = "";
        if (s.length > 0 && (s.charAt(0) == "-" || s.charAt(0) == "+" || s.charAt(0) == " ")) { sign = s.charAt(0); s = s.substr(1); }
        var pre:String = "";
        if (s.length > 1 && s.charAt(0) == "0" && (s.charAt(1) == "x" || s.charAt(1) == "X")) { pre = s.substr(0, 2); s = s.substr(2); }
        return sign + pre + LuaStr.zeros(width - s.length - sign.length - pre.length) + s;
      }
      return spaces(width - s.length) + s;
    }

    private static function spaces(n:int):String {
      var s:String = "";
      for (var i:int = 0; i < n; i++) { s += " "; }
      return s;
    }

    private static function format(vm:LuaVM, a:Array):String {
      var f:String = LuaStd.str(vm, a, 0, "format");
      var out:String = "";
      var arg:int = 0;
      var i:int = 0;
      while (i < f.length) {
        var c:int = f.charCodeAt(i++);
        if (c != 37) { out += String.fromCharCode(c); continue; }
        if (i >= f.length) { throw vm.error("invalid conversion '%' to 'format'"); }
        if (f.charCodeAt(i) == 37) { out += "%"; i++; continue; }
        var left:Boolean = false;
        var plus:Boolean = false;
        var space:Boolean = false;
        var alt:Boolean = false;
        var zero:Boolean = false;
        for (;; i++) {
          var fc:int = i < f.length ? f.charCodeAt(i) : 0;
          if (fc == 45) { left = true; }
          else if (fc == 43) { plus = true; }
          else if (fc == 32) { space = true; }
          else if (fc == 35) { alt = true; }
          else if (fc == 48) { zero = true; }
          else { break; }
        }
        var width:int = 0;
        while (i < f.length && f.charCodeAt(i) >= 48 && f.charCodeAt(i) <= 57) { width = width * 10 + f.charCodeAt(i++) - 48; }
        var prec:int = -1;
        if (i < f.length && f.charCodeAt(i) == 46) {
          i++;
          prec = 0;
          while (i < f.length && f.charCodeAt(i) >= 48 && f.charCodeAt(i) <= 57) { prec = prec * 10 + f.charCodeAt(i++) - 48; }
        }
        if (i >= f.length) { throw vm.error("invalid conversion '%" + f.substr(i - 1) + "' to 'format'"); }
        var conv:String = f.charAt(i++);
        arg++;
        var s:String;
        switch (conv) {
          case "d": case "i": {
            var n:Number = LuaStd.int_(vm, a, arg, "format");
            var digits:String = Math.abs(n).toFixed(0);
            if (prec >= 0 && digits.length < prec) { digits = LuaStr.zeros(prec - digits.length) + digits; }
            if (prec == 0 && n == 0) { digits = ""; }
            s = (n < 0 ? "-" : (plus ? "+" : (space ? " " : ""))) + digits;
            out += pad(s, width, left, zero && prec < 0);
            break;
          }
          case "u": {
            var un:Number = LuaStd.int_(vm, a, arg, "format");
            out += pad(un.toFixed(0), width, left, zero);
            break;
          }
          case "c":
            out += pad(LuaStr.byte(int(LuaStd.int_(vm, a, arg, "format")) & 255), width, left, false);
            break;
          case "x": case "X": case "o": {
            var xn:Number = LuaStd.int_(vm, a, arg, "format");
            if (xn < 0) { xn += 4294967296; }
            var radix:int = conv == "o" ? 8 : 16;
            var xs:String = xn.toString(radix);
            if (conv == "X") { xs = xs.toUpperCase(); }
            if (prec >= 0 && xs.length < prec) { xs = LuaStr.zeros(prec - xs.length) + xs; }
            if (alt && xn != 0) { xs = (conv == "o" ? "0" : (conv == "X" ? "0X" : "0x")) + xs; }
            out += pad(xs, width, left, zero && prec < 0);
            break;
          }
          case "e": case "E": case "f": case "F": case "g": case "G": {
            var fn:Number = LuaStd.num(vm, a, arg, "format");
            out += pad(floatText(fn, conv, prec, plus, space, alt), width, left, zero && fn == fn && fn != Infinity && fn != -Infinity);
            break;
          }
          case "s": {
            var str:String = vm.tostr(a.length > arg ? a[arg] : null);
            if (arg >= a.length) { throw LuaStd.argError(vm, arg, "format", "no value"); }
            if (prec >= 0) { str = str.substr(0, prec); }
            out += pad(str, width, left, false);
            break;
          }
          case "q":
            out += quote(vm, a.length > arg ? a[arg] : null);
            break;
          default:
            throw vm.error("invalid conversion '%" + conv + "' to 'format'");
        }
      }
      return out;
    }

    private static function floatText(n:Number, conv:String, prec:int, plus:Boolean, space:Boolean, alt:Boolean):String {
      var upper:Boolean = conv == "E" || conv == "G" || conv == "F";
      var body:String;
      if (n != n) { body = upper ? "NAN" : "nan"; }
      else if (n == Infinity || n == -Infinity) { body = upper ? "INF" : "inf"; if (n < 0) { body = "-" + body; } }
      else {
        if (prec < 0) { prec = 6; }
        var lower:String = conv.toLowerCase();
        if (lower == "f") { body = n.toFixed(prec); if (alt && prec == 0) { body += "."; } }
        else if (lower == "e") {
          body = n.toExponential(prec);
          var ei:int = body.indexOf("e");
          var ex:int = int(body.substr(ei + 1));
          body = body.substr(0, ei) + "e" + (ex < 0 ? "-" : "+") + (Math.abs(ex) < 10 ? "0" : "") + Math.abs(ex);
          if (upper) { body = body.toUpperCase(); }
        } else { body = LuaStr.general(n, prec, alt, upper); }
      }
      if (body.charAt(0) != "-") { body = (plus ? "+" : (space ? " " : "")) + body; }
      return body;
    }

    private static function quote(vm:LuaVM, v:*):String {
      if (v is String) {
        var s:String = v;
        var out:String = "\"";
        for (var i:int = 0; i < s.length; i++) {
          var c:int = s.charCodeAt(i);
          if (c == 34) { out += "\\\""; }
          else if (c == 92) { out += "\\\\"; }
          else if (c == 10) { out += "\\\n"; }
          else if (c == 13) { out += "\\r"; }
          else if (c == 0) { out += "\\0"; }
          else if (c < 32 || c == 127) { out += "\\" + c; }
          else { out += s.charAt(i); }
        }
        return out + "\"";
      }
      if (v is Number) {
        var n:Number = v;
        if (n == Math.floor(n) && Math.abs(n) < 1e15) { return vm.tostr(n); }
        return LuaStr.general(n, 17, false, false);
      }
      if (v == null || v is Boolean) { return vm.tostr(v); }
      throw vm.error("bad argument to 'format' (value has no literal form)");
    }
  }
}
