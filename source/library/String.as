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

package {
  /**
   * Text: a sequence of characters stored as UTF-8 bytes. String values are not objects, so this class
   * cannot be instantiated; it gives the methods that `"text".method()` calls and the static functions.
   */
  public final class String {
    /** Number of characters (bytes: strings are UTF-8). */
    public function get length():int { return strLen(this); }

    /** The character at `index` as a string, or "" when out of range. */
    public function charAt(index:int = 0):String { return strCharAt(this, index); }

    /** The code of the character at `index`. */
    public function charCodeAt(index:int = 0):int { return strCharCodeAt(this, index); }

    /** Substring of `len` characters starting at `start`. */
    public function substr(start:int = 0, len:int = 2147483647):String { return strSubstr(this, start, len); }

    /** Substring from `start` up to (not including) `end`. */
    public function substring(start:int = 0, end:int = 2147483647):String { return strSubstring(this, start, end); }

    /** Upper-case copy. */
    public function toUpperCase():String { return strCase(this, true); }

    /** Lower-case copy. */
    public function toLowerCase():String { return strCase(this, false); }

    /** Copy without leading and trailing white space. */
    public function trim():String { return strTrim(this); }

    /** Index of the first occurrence of `sub`, or -1. */
    private function find(sub:String):int { return strFind(this, sub); }

    /** The one-character string for a character code. */
    public static function fromCode(code:Number):String { return strFromCode(code); }

    /** A string holding the single raw byte `code` (for decoding UTF-8 byte by byte). */
    public static function fromByte(code:Number):String { return strFromByte(code); }

    public function toLocaleUpperCase():String { return toUpperCase(); }
    public function toLocaleLowerCase():String { return toLowerCase(); }
    public function toString():String { return this; }
    public function valueOf():String { return this; }

    /** String made of the given character codes (String.fromCharCode). */
    public static function fromCharCode(...codes):String {
      var out:String = "";
      var i:int = 0;
      while (i < codes.length) { out = out + String.fromCode(codes[i]); i += 1; }
      return out;
    }

    /** Index of the first occurrence of `sub` at or after `from`, or -1. */
    public function indexOf(sub:String, from:int = 0):int {
      var s:String = this;
      if (from <= 0) { return s.find(sub); }
      if (from > s.length) { return sub.length == 0 ? s.length : -1; }
      var i:int = s.substring(from, s.length).find(sub);
      return i < 0 ? -1 : i + from;
    }
    /** The substring of `s` from `start` up to (not including) `end`; negative indices count from the end. */
    public function slice(start:int = 0, end:int = 2147483647):String {
      var s:String = this;
      var n:int = s.length;
      var a:int = start;
      var b:int = end;
      if (a < 0) { a += n; }
      if (b < 0) { b += n; }
      if (a < 0) { a = 0; }
      if (b > n) { b = n; }
      if (a >= b) { return ""; }
      return s.substring(a, b);
    }
    /** Index of the last occurrence of `sub`, searching backwards from `from`, or -1. */
    public function lastIndexOf(sub:String, from:int = 2147483647):int {
      var s:String = this;
      var i:int = s.length - sub.length;
      if (from < i) { i = from; }
      while (i >= 0) {
        if (s.substr(i, sub.length) == sub) { return i; }
        i -= 1;
      }
      return -1;
    }
    /** Splits around `sep` (a String or RegExp); an empty separator gives one item per character. */
    public function split(sep:* = null, limit:int = 2147483647):Array {
      var s:String = this;
      var out:Array = new Array();
      if (sep == null) { out.push(s); return out; }
      var n:int = s.length;
      if (sep is RegExp) {
        var re:RegExp = sep;
        var from:int = 0;
        var last:int = 0;
        while (from <= n && out.length < limit) {
          if (!re.__find(s, from)) { break; }
          var ms:int = re.__matchStart();
          var me:int = re.__matchEnd();
          if (me == ms) {
            if (ms >= n) { break; }
            if (ms == last) { from = ms + 1; continue; }
          }
          out.push(s.substring(last, ms));
          var g:int = 1;
          while (g <= re.__groups() && out.length < limit) { out.push(re.__group(g)); g += 1; }
          last = me;
          from = me == ms ? me + 1 : me;
        }
        if (out.length < limit) { out.push(s.substring(last, n)); }
        return out;
      }
      var sepStr:String = String(sep);
      var m:int = sepStr.length;
      if (m == 0) {
        var c:int = 0;
        while (c < n && out.length < limit) { out.push(s.charAt(c)); c += 1; }
        return out;
      }
      var start:int = 0;
      var i:int = 0;
      while (i <= n - m && out.length < limit) {
        if (s.substr(i, m) == sepStr) {
          out.push(s.substring(start, i));
          i += m;
          start = i;
        } else {
          i += 1;
        }
      }
      if (out.length < limit) { out.push(s.substring(start, n)); }
      return out;
    }
    /** Expands $1..$9, $&, $$, $` and $' in a replacement template. */
    private function expand(template:String, re:RegExp):String {
      var s:String = this;
      if (template.indexOf("$") < 0) { return template; }
      var out:String = "";
      var i:int = 0;
      var n:int = template.length;
      while (i < n) {
        var ch:String = template.charAt(i);
        if (ch == "$" && i + 1 < n) {
          var nx:String = template.charAt(i + 1);
          var code:int = nx.charCodeAt(0);
          if (nx == "$") { out += "$"; i += 2; continue; }
          if (nx == "&") { out += s.substring(re.__matchStart(), re.__matchEnd()); i += 2; continue; }
          if (nx == "`") { out += s.substring(0, re.__matchStart()); i += 2; continue; }
          if (nx == "'") { out += s.substring(re.__matchEnd(), s.length); i += 2; continue; }
          if (code >= 48 && code <= 57) {
            var gi:int = code - 48;
            if (gi >= 1 && gi <= re.__groups()) {
              var gv:* = re.__group(gi);
              if (gv != null) { out += String(gv); }
              i += 2;
              continue;
            }
          }
        }
        out += ch;
        i += 1;
      }
      return out;
    }

    /** Replaces the first match of `pattern` (every match for a global RegExp) with `repl` (a String template or a function). */
    public function replace(pattern:*, repl:* = ""):String {
      var s:String = this;
      if (pattern is RegExp) {
        var re:RegExp = pattern;
        var out:String = "";
        var from:int = 0;
        var last:int = 0;
        var n:int = s.length;
        while (from <= n) {
          if (!re.__find(s, from)) { break; }
          var ms:int = re.__matchStart();
          var me:int = re.__matchEnd();
          out += s.substring(last, ms);
          if (repl is Function) {
            var fn:Function = repl;
            var g:int = re.__groups();
            var matched:String = s.substring(ms, me);
            if (g == 0) { out += String(fn(matched, ms, s)); }
            else if (g == 1) { out += String(fn(matched, re.__group(1), ms, s)); }
            else if (g == 2) { out += String(fn(matched, re.__group(1), re.__group(2), ms, s)); }
            else { out += String(fn(matched, re.__group(1), re.__group(2), re.__group(3), ms, s)); }
          } else {
            out += expand(String(repl), re);
          }
          last = me;
          from = me == ms ? me + 1 : me;
          if (me == ms && ms < n) { out += s.charAt(ms); last = ms + 1; }
          if (!re.global) { break; }
        }
        return out + s.substring(last, n);
      }
      var needle:String = String(pattern);
      var i:int = s.indexOf(needle);
      if (i < 0) { return s; }
      var text:String;
      if (repl is Function) {
        var f2:Function = repl;
        text = String(f2(needle, i, s));
      } else {
        text = String(repl);
      }
      return s.substring(0, i) + text + s.substring(i + needle.length, s.length);
    }
    /** Index of the first match of `pattern` (a String or RegExp), or -1. */
    public function search(pattern:*):int {
      var s:String = this;
      if (pattern is RegExp) {
        var re:RegExp = pattern;
        if (!re.__find(s, 0)) { return -1; }
        return re.__matchStart();
      }
      return s.indexOf(String(pattern));
    }
    /** The match (non-global) or all matches (global) of `pattern`, or null. */
    public function match(pattern:*):Array {
      var s:String = this;
      var re:RegExp;
      if (pattern is RegExp) { re = pattern; } else { re = new RegExp(String(pattern), ""); }
      if (!re.global) {
        var saved:int = re.lastIndex;
        var r:Array = re.exec(s);
        re.lastIndex = saved;
        return r;
      }
      var out:Array = new Array();
      var from:int = 0;
      while (from <= s.length && re.__find(s, from)) {
        out.push(s.substring(re.__matchStart(), re.__matchEnd()));
        from = re.__matchEnd() == re.__matchStart() ? re.__matchEnd() + 1 : re.__matchEnd();
      }
      if (out.length == 0) { return null; }
      return out;
    }
    /** `s` followed by up to three more strings. */
    public function concat(a:* = null, b:* = null, c:* = null):String {
      var s:String = this;
      var out:String = s;
      if (a != null) { out = out + String(a); }
      if (b != null) { out = out + String(b); }
      if (c != null) { out = out + String(c); }
      return out;
    }
    /** Negative, zero or positive according to the order of `a` and `b`. */
    public function localeCompare(b:String):int {
      var a:String = this;
      if (a < b) { return -1; }
      if (a > b) { return 1; }
      return 0;
    }
  }
}
