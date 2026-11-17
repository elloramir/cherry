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
  /** Strings as the bytes Lua sees. */
  internal class LuaStr {
    /** The string made of exactly these byte values. */
    public static function bytes(codes:Array):String {
      var n:int = codes.length;
      var p:int = strAlloc(n);
      for (var i:int = 0; i < n; i++) { __memStoreU8(p + i, codes[i]); }
      return __addrStr(p);
    }

    /** The one-byte string of `code` (0..255). */
    public static function byte(code:int):String {
      return code < 128 ? String.fromCharCode(code) : bytes([code]);
    }

    /** A number in Lua's text: integers without a point, "inf", "-inf" and "nan" as the C library prints them. */
    public static function number(n:Number):String {
      if (n != n) { return n < 0 ? "-nan" : "nan"; }
      if (n == Infinity) { return "inf"; }
      if (n == -Infinity) { return "-inf"; }
      if (n == Math.floor(n) && Math.abs(n) < 1e15) { return n == 0 && 1 / n < 0 ? "-0" : "" + n; }
      return general(n, 14, false, false);
    }

    /** The text of `n` as C's %g: `prec` significant digits, the shorter of the fixed and the exponent forms. */
    public static function general(n:Number, prec:int, alt:Boolean, upper:Boolean):String {
      if (n != n) { return upper ? "NAN" : "nan"; }
      if (n == Infinity) { return upper ? "INF" : "inf"; }
      if (n == -Infinity) { return upper ? "-INF" : "-inf"; }
      if (prec == 0) { prec = 1; }
      if (n == 0) { return (1 / n < 0 ? "-0" : "0") + (alt && prec > 1 ? "." + zeros(prec - 1) : ""); }
      var e:String = n.toExponential(prec - 1);
      var x:int = int(e.substr(e.indexOf("e") + 1));
      var out:String;
      if (x < -4 || x >= prec) {
        var mant:String = e.substr(0, e.indexOf("e"));
        if (!alt) { mant = stripZeros(mant); }
        out = mant + (upper ? "E" : "e") + (x < 0 ? "-" : "+") + (Math.abs(x) < 10 ? "0" : "") + Math.abs(x);
      } else {
        out = n.toFixed(prec - 1 - x);
        if (!alt) { out = stripZeros(out); }
      }
      return out;
    }

    public static function stripZeros(s:String):String {
      if (s.indexOf(".") < 0) { return s; }
      var end:int = s.length;
      while (end > 0 && s.charCodeAt(end - 1) == 48) { end--; }
      if (end > 0 && s.charCodeAt(end - 1) == 46) { end--; }
      return s.substring(0, end);
    }

    public static function zeros(n:int):String {
      var s:String = "";
      for (var i:int = 0; i < n; i++) { s += "0"; }
      return s;
    }

    /** The number a text stands for (decimal or 0x hexadecimal, spaces around allowed), or NaN. */
    public static function parse(text:String):Number {
      var s:String = trim(text);
      if (s.length == 0) { return NaN; }
      var neg:Boolean = false;
      var i:int = 0;
      var c:int = s.charCodeAt(0);
      if (c == 45 || c == 43) { neg = c == 45; i = 1; }
      if (i >= s.length) { return NaN; }
      var r:Number;
      if (s.length > i + 1 && s.charCodeAt(i) == 48 && (s.charCodeAt(i + 1) == 120 || s.charCodeAt(i + 1) == 88)) {
        r = 0;
        var any:Boolean = false;
        for (var j:int = i + 2; j < s.length; j++) {
          var d:int = digit(s.charCodeAt(j));
          if (d < 0 || d > 15) { return NaN; }
          r = r * 16 + d;
          any = true;
        }
        if (!any) { return NaN; }
      } else {
        var dot:Boolean = false;
        var exp:Boolean = false;
        var digits:Boolean = false;
        for (var q:int = i; q < s.length; q++) {
          var ch:int = s.charCodeAt(q);
          if (ch >= 48 && ch <= 57) { digits = true; }
          else if (ch == 46 && !dot && !exp) { dot = true; }
          else if ((ch == 101 || ch == 69) && digits && !exp) {
            exp = true;
            if (q + 1 < s.length && (s.charCodeAt(q + 1) == 43 || s.charCodeAt(q + 1) == 45)) { q++; }
            if (q + 1 >= s.length) { return NaN; }
          }
          else { return NaN; }
        }
        if (!digits) { return NaN; }
        r = Number(s.substr(i));
      }
      return neg ? -r : r;
    }

    public static function digit(c:int):int {
      if (c >= 48 && c <= 57) { return c - 48; }
      if (c >= 97 && c <= 122) { return c - 97 + 10; }
      if (c >= 65 && c <= 90) { return c - 65 + 10; }
      return -1;
    }

    public static function trim(s:String):String {
      var a:int = 0;
      var b:int = s.length;
      while (a < b && isSpace(s.charCodeAt(a))) { a++; }
      while (b > a && isSpace(s.charCodeAt(b - 1))) { b--; }
      return s.substring(a, b);
    }

    public static function isSpace(c:int):Boolean { return c == 32 || (c >= 9 && c <= 13); }
  }
}
