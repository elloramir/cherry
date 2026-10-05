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
  import cherry.collections.Dictionary;

  /** JSON text conversion: JSON.stringify(value) and JSON.parse(text). */
  public class JSON {
    private var text:String;
    private var pos:int;

    /** Converts a value to JSON. `space` (a number of spaces or a string) pretty-prints. Instances of your classes become objects of their public fields. */
    public static function stringify(value:*, replacer:* = null, space:* = null):String {
      var indent:String = "";
      if (space is String) { indent = String(space); }
      else if (space is Number) {
        var n:int = space;
        while (indent.length < n && indent.length < 10) { indent += " "; }
      }
      return write(value, indent, "");
    }

    private static function quote(s:String):String {
      var out:String = "\"";
      var i:int = 0;
      while (i < s.length) {
        var c:int = str_charCodeAt(s, i);
        if (c == 34) { out += "\\\""; }
        else if (c == 92) { out += "\\\\"; }
        else if (c == 10) { out += "\\n"; }
        else if (c == 13) { out += "\\r"; }
        else if (c == 9) { out += "\\t"; }
        else if (c == 8) { out += "\\b"; }
        else if (c == 12) { out += "\\f"; }
        else if (c < 32) {
          var hex:String = num_toString(c, 16);
          while (hex.length < 4) { hex = "0" + hex; }
          out += "\\u" + hex;
        }
        else { out += str_charAt(s, i); }
        i += 1;
      }
      return out + "\"";
    }

    private static function write(v:*, indent:String, cur:String):String {
      if (v == null) { return "null"; }
      if (v is String) { return quote(String(v)); }
      if (v is Boolean) { return v ? "true" : "false"; }
      if (v is Number) {
        var d:Number = v;
        if (isNaN(d) || !isFinite(d)) { return "null"; }
        return String(d);
      }
      var inner:String = cur + indent;
      var nl:String = indent.length > 0 ? "\n" : "";
      var sep:String = indent.length > 0 ? ",\n" : ",";
      var colon:String = indent.length > 0 ? ": " : ":";
      if (v is Date) { var dt:Date = v; return quote(dt.toISOString()); }
      if (v is Array) {
        var a:Array = v;
        if (a.length == 0) { return "[]"; }
        var parts:Array = new Array();
        var i:int = 0;
        while (i < a.length) { parts.push(inner + write(a[i], indent, inner)); i += 1; }
        return "[" + nl + parts.join(sep) + nl + cur + "]";
      }
      if (v is Object) {
        var o:Object = v;
        if (o.__count() == 0) { return "{}"; }
        var fields:Array = new Array();
        var k:int = 0;
        while (k < o.__count()) {
          fields.push(inner + quote(o.__keyAt(k)) + colon + write(o.__valueAt(k), indent, inner));
          k += 1;
        }
        return "{" + nl + fields.join(sep) + nl + cur + "}";
      }
      if (v is Dictionary) {
        var dict:Dictionary = v;
        if (dict.count == 0) { return "{}"; }
        var dfields:Array = new Array();
        var m:int = 0;
        while (m < dict.count) {
          dfields.push(inner + quote(String(dict.keyAt(m))) + colon + write(dict.valueAt(m), indent, inner));
          m += 1;
        }
        return "{" + nl + dfields.join(sep) + nl + cur + "}";
      }
      var names:Array = __reflect_names(v).split(",");
      if (names.length == 0 || String(names[0]).length == 0) { return "{}"; }
      var cf:Array = new Array();
      var n2:int = 0;
      while (n2 < names.length) {
        cf.push(inner + quote(String(names[n2])) + colon + write(__reflect_get(v, String(names[n2])), indent, inner));
        n2 += 1;
      }
      return "{" + nl + cf.join(sep) + nl + cur + "}";
    }

    /** Parses JSON text into Objects, Arrays, Strings, Numbers, Booleans and null. */
    public static function parse(text:String, reviver:Function = null):* {
      var p:JSON = new JSON();
      p.text = text;
      p.pos = 0;
      var v:* = p.readValue();
      p.skipSpace();
      if (p.pos < text.length) { throw new Error("JSON: unexpected text after the value at " + p.pos); }
      return v;
    }

    private function fail(what:String):void {
      throw new Error("JSON: " + what + " at position " + pos);
    }

    private function skipSpace():void {
      while (pos < text.length) {
        var c:int = str_charCodeAt(text, pos);
        if (c == 32 || c == 9 || c == 10 || c == 13) { pos += 1; } else { break; }
      }
    }

    private function readValue():* {
      skipSpace();
      if (pos >= text.length) { fail("unexpected end"); }
      var c:int = str_charCodeAt(text, pos);
      if (c == 123) { return readObject(); }
      if (c == 91) { return readArray(); }
      if (c == 34) { return readString(); }
      if (c == 116 && str_substr(text, pos, 4) == "true") { pos += 4; return true; }
      if (c == 102 && str_substr(text, pos, 5) == "false") { pos += 5; return false; }
      if (c == 110 && str_substr(text, pos, 4) == "null") { pos += 4; return null; }
      return readNumber();
    }

    private function readNumber():Number {
      var start:int = pos;
      while (pos < text.length) {
        var c:int = str_charCodeAt(text, pos);
        if ((c >= 48 && c <= 57) || c == 45 || c == 43 || c == 46 || c == 101 || c == 69) { pos += 1; } else { break; }
      }
      if (pos == start) { fail("unexpected character"); }
      return parseFloat(str_substring(text, start, pos));
    }

    private function readString():String {
      pos += 1;
      var out:String = "";
      while (true) {
        if (pos >= text.length) { fail("unterminated string"); }
        var c:int = str_charCodeAt(text, pos);
        if (c == 34) { pos += 1; break; }
        if (c == 92) {
          pos += 1;
          var e:String = str_charAt(text, pos);
          if (e == "n") { out += "\n"; }
          else if (e == "t") { out += "\t"; }
          else if (e == "r") { out += "\r"; }
          else if (e == "b") { out += "\b"; }
          else if (e == "f") { out += "\f"; }
          else if (e == "u") {
            out += str_fromCode(parseInt(str_substr(text, pos + 1, 4), 16));
            pos += 4;
          }
          else { out += e; }
          pos += 1;
        } else {
          out += str_charAt(text, pos);
          pos += 1;
        }
      }
      return out;
    }

    private function readArray():Array {
      pos += 1;
      var out:Array = new Array();
      skipSpace();
      if (str_charCodeAt(text, pos) == 93) { pos += 1; return out; }
      while (true) {
        out.push(readValue());
        skipSpace();
        var c:int = str_charCodeAt(text, pos);
        pos += 1;
        if (c == 93) { break; }
        if (c != 44) { fail("expected , or ]"); }
      }
      return out;
    }

    private function readObject():Object {
      pos += 1;
      var out:Object = new Object();
      skipSpace();
      if (str_charCodeAt(text, pos) == 125) { pos += 1; return out; }
      while (true) {
        skipSpace();
        if (str_charCodeAt(text, pos) != 34) { fail("expected a string key"); }
        var key:String = readString();
        skipSpace();
        if (str_charCodeAt(text, pos) != 58) { fail("expected :"); }
        pos += 1;
        out.__setKey(key, readValue());
        skipSpace();
        var c:int = str_charCodeAt(text, pos);
        pos += 1;
        if (c == 125) { break; }
        if (c != 44) { fail("expected , or }"); }
      }
      return out;
    }
  }
}
