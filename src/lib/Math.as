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
  /** Mathematical constants and functions. */
  public class Math {
    /** The ratio of a circle's circumference to its diameter. */
    public static const PI:Number = 3.141592653589793;
    /** Euler's number. */
    public static const E:Number = 2.718281828459045;
    /** Natural logarithm of 2. */
    public static const LN2:Number = 0.6931471805599453;
    /** Natural logarithm of 10. */
    public static const LN10:Number = 2.302585092994046;
    /** Base-2 logarithm of E. */
    public static const LOG2E:Number = 1.4426950408889634;
    /** Base-10 logarithm of E. */
    public static const LOG10E:Number = 0.4342944819032518;
    /** Square root of 2. */
    public static const SQRT2:Number = 1.4142135623730951;
    /** Square root of 1/2. */
    public static const SQRT1_2:Number = 0.7071067811865476;

    /** Absolute value. */
    public static native function abs(x:Number):Number;
    /** Square root. */
    public static native function sqrt(x:Number):Number;
    /** Largest integer not greater than x. */
    public static native function floor(x:Number):Number;
    /** Smallest integer not less than x. */
    public static native function ceil(x:Number):Number;
    /** Nearest integer (halves round up). */
    public static native function round(x:Number):Number;
    /** Sine of an angle in radians. */
    public static native function sin(x:Number):Number;
    /** Cosine of an angle in radians. */
    public static native function cos(x:Number):Number;
    /** Tangent of an angle in radians. */
    public static native function tan(x:Number):Number;
    /** Arc sine, in radians. */
    public static native function asin(x:Number):Number;
    /** Arc cosine, in radians. */
    public static native function acos(x:Number):Number;
    /** Arc tangent, in radians. */
    public static native function atan(x:Number):Number;
    /** E raised to the power x. */
    public static native function exp(x:Number):Number;
    /** Natural logarithm. */
    public static native function log(x:Number):Number;
    /** `x` raised to the power `y`. */
    public static native function pow(x:Number, y:Number):Number;
    /** Angle in radians of the point (x, y), measured from the positive x axis. */
    public static native function atan2(y:Number, x:Number):Number;
    public static native function __min2(a:Number, b:Number):Number;
    public static native function __max2(a:Number, b:Number):Number;

    /** Largest of the arguments (-Infinity when there are none). */
    public static function max(a:Number = -Infinity, b:Number = -Infinity, ...rest):Number {
      var m:Number = __max2(a, b);
      var i:int = 0;
      while (i < rest.length) { m = __max2(m, rest[i]); i += 1; }
      return m;
    }

    /** Smallest of the arguments (Infinity when there are none). */
    public static function min(a:Number = Infinity, b:Number = Infinity, ...rest):Number {
      var m:Number = __min2(a, b);
      var i:int = 0;
      while (i < rest.length) { m = __min2(m, rest[i]); i += 1; }
      return m;
    }
    /** Pseudo-random number in [0, 1). */
    public static native function random():Number;
  }
}
