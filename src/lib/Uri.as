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
  private function uriEncode(s:String, keep:String):String {
    var hex:String = "0123456789ABCDEF";
    var out:String = "";
    var i:int = 0;
    while (i < s.length) {
      var c:int = str_charCodeAt(s, i);
      var ch:String = str_charAt(s, i);
      var plain:Boolean = (c >= 48 && c <= 57) || (c >= 65 && c <= 90) || (c >= 97 && c <= 122) || str_indexOf(keep, ch) >= 0;
      if (plain) { out += ch; }
      else { out += "%" + str_charAt(hex, (c >> 4) & 15) + str_charAt(hex, c & 15); }
      i += 1;
    }
    return out;
  }

  private function uriDecode(s:String, reserved:String):String {
    var out:String = "";
    var i:int = 0;
    while (i < s.length) {
      var ch:String = str_charAt(s, i);
      if (ch == "%" && i + 2 < s.length) {
        var code:Number = parseInt(str_substr(s, i + 1, 2), 16);
        if (isNaN(code)) { throw new URIError("URI malformed"); }
        var dec:String = str_fromByte(code);
        if (code < 128 && str_indexOf(reserved, dec) >= 0) { out += str_substr(s, i, 3); } else { out += dec; }
        i += 3;
      } else {
        out += ch;
        i += 1;
      }
    }
    return out;
  }

  /** Escapes every character except letters, digits and - _ . ! ~ * ' ( ). */
  public function encodeURIComponent(s:String):String { return uriEncode(s, "-_.!~*'()"); }

  /** Escapes a whole URI: like encodeURIComponent but keeps ; / ? : @ & = + $ , #. */
  public function encodeURI(s:String):String { return uriEncode(s, "-_.!~*'();/?:@&=+$,#"); }

  /** Reverses encodeURIComponent. */
  public function decodeURIComponent(s:String):String { return uriDecode(s, ""); }

  /** Reverses encodeURI (reserved characters stay escaped). */
  public function decodeURI(s:String):String { return uriDecode(s, ";/?:@&=+$,#"); }

  /** Legacy escaping: everything but letters, digits and @ * _ + - . / becomes %XX. */
  public function escape(s:String):String { return uriEncode(s, "@*_+-./"); }

  /** Reverses escape. */
  public function unescape(s:String):String { return uriDecode(s, ""); }
}
