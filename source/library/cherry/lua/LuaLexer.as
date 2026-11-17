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
  /** Turns the text of a chunk into tokens, one at a time. `t` is the kind: "name", "string", "number", "eof", or the keyword or symbol itself. */
  internal class LuaLexer {
    private static const KEYWORDS:String = " and break do else elseif end false for function goto if in local nil not or repeat return then true until while ";

    public var t:String = "";
    public var v:*;
    public var line:int = 1;
    public var chunk:String;
    private var src:String;
    private var pos:int = 0;
    private var aheadT:String;
    private var aheadV:*;
    private var aheadLine:int;
    private var hasAhead:Boolean = false;

    public function LuaLexer(src:String, chunk:String) {
      this.src = src;
      this.chunk = chunk;
      if (src.length > 0 && src.charCodeAt(0) == 35) {
        while (pos < src.length && src.charCodeAt(pos) != 10) { pos++; }
      }
    }

    public function error(msg:String, near:String = null):LuaError {
      return new LuaError(chunk + ":" + line + ": " + msg + (near != null ? " near " + near : ""));
    }

    /** The text of the current token, for messages. */
    public function describe():String {
      if (t == "eof") { return "<eof>"; }
      if (t == "name" || t == "string") { return "'" + v + "'"; }
      if (t == "number") { return "'" + LuaStr.number(v) + "'"; }
      return "'" + t + "'";
    }

    /** Moves to the next token. */
    public function next():void {
      if (hasAhead) {
        t = aheadT;
        v = aheadV;
        line = aheadLine;
        hasAhead = false;
        return;
      }
      scan();
    }

    /** The kind of the token after the current one. */
    public function peek():String {
      if (!hasAhead) {
        var st:String = t;
        var sv:* = v;
        var sl:int = line;
        scan();
        aheadT = t;
        aheadV = v;
        aheadLine = line;
        hasAhead = true;
        t = st;
        v = sv;
        line = sl;
      }
      return aheadT;
    }

    private function scan():void {
      skip();
      v = null;
      if (pos >= src.length) { t = "eof"; return; }
      var c:int = src.charCodeAt(pos);
      if (isAlpha(c)) {
        var start:int = pos;
        while (pos < src.length && (isAlpha(src.charCodeAt(pos)) || isDigit(src.charCodeAt(pos)))) { pos++; }
        var word:String = src.substring(start, pos);
        if (KEYWORDS.indexOf(" " + word + " ") >= 0) { t = word; } else { t = "name"; v = word; }
        return;
      }
      if (isDigit(c) || (c == 46 && pos + 1 < src.length && isDigit(src.charCodeAt(pos + 1)))) { number(); return; }
      if (c == 34 || c == 39) { quoted(c); return; }
      if (c == 91) {
        var lvl:int = longLevel();
        if (lvl >= 0) { t = "string"; v = longString(lvl); return; }
      }
      pos++;
      var n:int = pos < src.length ? src.charCodeAt(pos) : 0;
      switch (c) {
        case 61: if (n == 61) { pos++; t = "=="; } else { t = "="; } return;
        case 126: if (n == 61) { pos++; t = "~="; } else { t = "~"; } return;
        case 60: if (n == 61) { pos++; t = "<="; } else if (n == 60) { pos++; t = "<<"; } else { t = "<"; } return;
        case 62: if (n == 61) { pos++; t = ">="; } else if (n == 62) { pos++; t = ">>"; } else { t = ">"; } return;
        case 47: if (n == 47) { pos++; t = "//"; } else { t = "/"; } return;
        case 58: if (n == 58) { pos++; t = "::"; } else { t = ":"; } return;
        case 46:
          if (n == 46) {
            pos++;
            if (pos < src.length && src.charCodeAt(pos) == 46) { pos++; t = "..."; } else { t = ".."; }
          } else { t = "."; }
          return;
      }
      var ch:String = String.fromCharCode(c);
      if ("+-*%^#&|(){}[];,".indexOf(ch) >= 0) { t = ch; return; }
      throw error("unexpected symbol", "'" + ch + "'");
    }

    private function isAlpha(c:int):Boolean { return (c >= 97 && c <= 122) || (c >= 65 && c <= 90) || c == 95; }
    private function isDigit(c:int):Boolean { return c >= 48 && c <= 57; }

    private function skip():void {
      while (pos < src.length) {
        var c:int = src.charCodeAt(pos);
        if (c == 10) { line++; pos++; }
        else if (c == 32 || c == 9 || c == 13 || c == 11 || c == 12) { pos++; }
        else if (c == 45 && pos + 1 < src.length && src.charCodeAt(pos + 1) == 45) {
          pos += 2;
          if (pos < src.length && src.charCodeAt(pos) == 91) {
            var lvl:int = longLevel();
            if (lvl >= 0) { longString(lvl); continue; }
          }
          while (pos < src.length && src.charCodeAt(pos) != 10) { pos++; }
        }
        else { return; }
      }
    }

    private function longLevel():int {
      var p:int = pos + 1;
      var lvl:int = 0;
      while (p < src.length && src.charCodeAt(p) == 61) { lvl++; p++; }
      if (p < src.length && src.charCodeAt(p) == 91) { return lvl; }
      return -1;
    }

    private function longString(lvl:int):String {
      var startLine:int = line;
      pos += lvl + 2;
      if (pos < src.length && src.charCodeAt(pos) == 13) { pos++; }
      if (pos < src.length && src.charCodeAt(pos) == 10) { pos++; line++; }
      var close:String = "]";
      for (var q:int = 0; q < lvl; q++) { close += "="; }
      close += "]";
      var end:int = src.indexOf(close, pos);
      if (end < 0) { line = startLine; throw error("unfinished long string/comment", "<eof>"); }
      var body:String = src.substring(pos, end);
      for (var i:int = 0; i < body.length; i++) { if (body.charCodeAt(i) == 10) { line++; } }
      pos = end + close.length;
      return body;
    }

    private function number():void {
      var start:int = pos;
      var hex:Boolean = src.charCodeAt(pos) == 48 && pos + 1 < src.length && (src.charCodeAt(pos + 1) == 120 || src.charCodeAt(pos + 1) == 88);
      if (hex) { pos += 2; }
      for (;;) {
        if (pos >= src.length) { break; }
        var c:int = src.charCodeAt(pos);
        var isExp:Boolean = hex ? (c == 112 || c == 80) : (c == 101 || c == 69);
        if (isExp) {
          pos++;
          if (pos < src.length && (src.charCodeAt(pos) == 43 || src.charCodeAt(pos) == 45)) { pos++; }
        } else if (isDigit(c) || c == 46 || isAlpha(c)) { pos++; }
        else { break; }
      }
      var text:String = src.substring(start, pos);
      var n:Number = LuaStr.parse(text);
      if (n != n) { throw error("malformed number", "'" + text + "'"); }
      t = "number";
      v = n;
    }

    private function quoted(q:int):void {
      pos++;
      var out:String = "";
      var run:int = pos;
      for (;;) {
        if (pos >= src.length) { throw error("unfinished string", "<eof>"); }
        var c:int = src.charCodeAt(pos);
        if (c == q) { break; }
        if (c == 10) { throw error("unfinished string", "'" + src.substring(run - 1, pos) + "'"); }
        if (c != 92) { pos++; continue; }
        out += src.substring(run, pos);
        pos++;
        var e:int = pos < src.length ? src.charCodeAt(pos) : 0;
        pos++;
        switch (e) {
          case 110: out += "\n"; break;
          case 116: out += "\t"; break;
          case 114: out += "\r"; break;
          case 97: out += LuaStr.byte(7); break;
          case 98: out += LuaStr.byte(8); break;
          case 102: out += LuaStr.byte(12); break;
          case 118: out += LuaStr.byte(11); break;
          case 92: out += "\\"; break;
          case 34: out += "\""; break;
          case 39: out += "'"; break;
          case 10: out += "\n"; line++; break;
          case 120:
            var h:int = 0;
            for (var i:int = 0; i < 2; i++) {
              var d:int = pos < src.length ? LuaStr.digit(src.charCodeAt(pos)) : -1;
              if (d < 0 || d > 15) { throw error("hexadecimal digit expected", "'\\x'"); }
              h = h * 16 + d;
              pos++;
            }
            out += LuaStr.byte(h);
            break;
          case 122:
            while (pos < src.length && LuaStr.isSpace(src.charCodeAt(pos))) {
              if (src.charCodeAt(pos) == 10) { line++; }
              pos++;
            }
            break;
          case 117:
            if (pos >= src.length || src.charCodeAt(pos) != 123) { throw error("missing '{' in \\u{xxxx}", "'\\u'"); }
            pos++;
            var cp:Number = 0;
            while (pos < src.length && src.charCodeAt(pos) != 125) {
              var dd:int = LuaStr.digit(src.charCodeAt(pos));
              if (dd < 0 || dd > 15) { throw error("hexadecimal digit expected", "'\\u'"); }
              cp = cp * 16 + dd;
              pos++;
            }
            pos++;
            out += utf8(cp);
            break;
          default:
            if (e >= 48 && e <= 57) {
              var val:int = e - 48;
              for (var k:int = 0; k < 2 && pos < src.length && isDigit(src.charCodeAt(pos)); k++) {
                val = val * 10 + src.charCodeAt(pos) - 48;
                pos++;
              }
              if (val > 255) { throw error("decimal escape too large", "'\\" + val + "'"); }
              out += LuaStr.byte(val);
            } else {
              throw error("invalid escape sequence", "'\\" + String.fromCharCode(e) + "'");
            }
        }
        run = pos;
      }
      out += src.substring(run, pos);
      pos++;
      t = "string";
      v = out;
    }

    private function utf8(cp:Number):String {
      var c:int = int(cp);
      if (c < 128) { return LuaStr.byte(c); }
      if (c < 2048) { return LuaStr.bytes([192 | (c >> 6), 128 | (c & 63)]); }
      if (c < 65536) { return LuaStr.bytes([224 | (c >> 12), 128 | ((c >> 6) & 63), 128 | (c & 63)]); }
      return LuaStr.bytes([240 | (c >> 18), 128 | ((c >> 12) & 63), 128 | ((c >> 6) & 63), 128 | (c & 63)]);
    }
  }
}
