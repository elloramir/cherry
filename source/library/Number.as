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
   * 64-bit floating point number. Number values are not objects, so this class cannot be
   * instantiated; it gives the methods of `(12).toString()` and the constants `Number.MAX_VALUE`...
   */
  public final class Number {
    /** The largest finite number. */
    public static const MAX_VALUE:Number = 1.7976931348623157e308;
    /** The smallest positive number. */
    public static const MIN_VALUE:Number = 5e-324;
    /** Not a number. */
    public static const NaN:Number = 0 / 0;
    /** Positive infinity. */
    public static const POSITIVE_INFINITY:Number = 1 / 0;
    /** Negative infinity. */
    public static const NEGATIVE_INFINITY:Number = -1 / 0;

    /** The number with `digits` digits after the decimal point. */
    public function toFixed(digits:Number = 0):String { return numFormat(1, this, digits); }

    /** The number with `digits` significant digits. */
    public function toPrecision(digits:Number = 1):String { return numFormat(2, this, digits); }

    /** The number in exponent notation with `digits` digits after the point. */
    public function toExponential(digits:Number = 6):String { return numFormat(3, this, digits); }

    /** Text in the given radix (2 to 36); the fraction is dropped for radixes other than 10. */
    public function toString(radix:Number = 10):String {
      var n:Number = this;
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
        s = digits.charAt(d) + s;
        ip = Math.floor(ip / radix);
      }
      return neg ? "-" + s : s;
    }

    public function valueOf():Number { return this; }
  }

  /** Constants of the 32-bit signed integer type. */
  public final class int {
    public static const MAX_VALUE:int = 2147483647;
    public static const MIN_VALUE:int = -2147483648;
  }

  /** Constants of the 32-bit unsigned integer type. */
  public final class uint {
    public static const MAX_VALUE:uint = 4294967295;
    public static const MIN_VALUE:uint = 0;
  }
}
