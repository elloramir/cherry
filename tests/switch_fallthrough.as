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
  public class Main {
    static function name(n:int):String {
      var out:String = "";
      switch (n) {
        case 1: out += "one ";
        case 2: out += "two "; break;
        case 3:
        case 4: out += "three-or-four "; break;
        default: out += "other ";
        case 5: out += "five ";
      }
      return out;
    }
    public static function main():void {
      for (var i:int = 0; i <= 5; i++) { trace(i + ": " + name(i)); }
      var s:String = "ab" + "c";
      switch (s) { case "abc": trace("computed string matches"); break; default: trace("no"); }
      var any:* = 7;
      switch (any) { case 7: trace("any seven"); break; }
      for (var j:int = 0; j < 4; j++) { switch (j) { case 1: continue; case 3: break; default: trace("j" + j); } }
    }
  }
}
