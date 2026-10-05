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
  /** Text of `n` in the given radix (2 to 36); fractions are dropped for radix other than 10. */
  public function num_toString(n:Number, radix:Number = 10):String {
    if (radix == 10) { return String(n); }
    if (n != n) { return "NaN"; }
    var neg:Boolean = n < 0;
    var v:Number = neg ? -n : n;
    var ip:Number = Math.floor(v);
    var digits:String = "0123456789abcdefghijklmnopqrstuvwxyz";
    var s:String = "";
    if (ip == 0) { s = "0"; }
    while (ip > 0) {
      var d:int = ip % radix;
      s = str_charAt(digits, d) + s;
      ip = Math.floor(ip / radix);
    }
    return neg ? "-" + s : s;
  }

  public function num_valueOf(n:Number):Number { return n; }
}
