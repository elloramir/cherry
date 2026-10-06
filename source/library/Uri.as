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
      var c:int = s.charCodeAt(i);
      var ch:String = s.charAt(i);
      var plain:Boolean = (c >= 48 && c <= 57) || (c >= 65 && c <= 90) || (c >= 97 && c <= 122) || keep.indexOf(ch) >= 0;
      if (plain) { out += ch; }
      else { out += "%" + hex.charAt((c >> 4) & 15) + hex.charAt(c & 15); }
      i += 1;
    }
    return out;
  }

  private function uriDecode(s:String, reserved:String, fn:String):String {
    var out:String = "";
    var i:int = 0;
    while (i < s.length) {
      var ch:String = s.charAt(i);
      if (ch == "%") {
        var code:Number = i + 2 < s.length ? parseInt(s.substr(i + 1, 2), 16) : NaN;
        if (isNaN(code)) { throw new URIError("Error #1052: Invalid URI passed to " + fn + " function.", 1052); }
        var dec:String = String.fromByte(code);
        if (code < 128 && reserved.indexOf(dec) >= 0) { out += s.substr(i, 3); } else { out += dec; }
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
  public function decodeURIComponent(s:String):String { return uriDecode(s, "", "decodeURIComponent"); }

  /** Reverses encodeURI (reserved characters stay escaped). */
  public function decodeURI(s:String):String { return uriDecode(s, ";/?:@&=+$,#", "decodeURI"); }

  /** Legacy escaping: everything but letters, digits and @ * _ + - . / becomes %XX. */
  public function escape(s:String):String { return uriEncode(s, "@*_+-./"); }

  /** Reverses escape. */
  public function unescape(s:String):String { return uriDecode(s, "", "unescape"); }
}
