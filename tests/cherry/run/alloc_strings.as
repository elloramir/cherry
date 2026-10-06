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
    public function Main() {
      var s:String = "";
      for (var i:int = 0; i < 30000; i++) {
        s += "ab";
      }
      trace(s.length);
      trace(s.charAt(0));
      trace(s.charAt(100));
      trace(s.charAt(29999));

      var strings:Array = [];
      for (var j:int = 0; j < 200; j++) {
        var str:String = "";
        for (var k:int = 0; k < j + 1; k++) {
          str += "x";
        }
        strings.push(str);
      }

      var ok:Boolean = true;
      for (var idx:int = 0; idx < 200; idx++) {
        var len:int = (strings[idx] as String).length;
        if (len != idx + 1) {
          ok = false;
        }
        for (var pos:int = 0; pos < len; pos++) {
          if ((strings[idx] as String).charAt(pos) != "x") {
            ok = false;
          }
        }
      }
      trace(ok);

      for (var m:int = 0; m < 100; m++) {
        strings[m] = null;
      }

      for (var n:int = 0; n < 100; n++) {
        var newStr:String = "";
        var ch:String = String.fromCharCode(65 + (n % 26));
        for (var p:int = 0; p < (n + 1) * 7; p++) {
          newStr += ch;
        }
        strings[n] = newStr;
      }

      ok = true;
      for (var idx2:int = 100; idx2 < 200; idx2++) {
        var s2:String = strings[idx2] as String;
        if (s2.length != idx2 + 1) {
          ok = false;
        }
        for (var pos2:int = 0; pos2 < s2.length; pos2++) {
          if (s2.charAt(pos2) != "x") {
            ok = false;
          }
        }
      }
      trace(ok);

      for (var idx3:int = 0; idx3 < 100; idx3++) {
        var s3:String = strings[idx3] as String;
        var expected:String = String.fromCharCode(65 + (idx3 % 26));
        var exp_len:int = (idx3 + 1) * 7;
        if (s3.length != exp_len) {
          ok = false;
        }
        for (var pos3:int = 0; pos3 < s3.length; pos3++) {
          if (s3.charAt(pos3) != expected) {
            ok = false;
          }
        }
      }
      trace(ok);
    }
  }
}
