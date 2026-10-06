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

package cherry.test {
  /** Checks for tests: each one throws an Error that names the check when it fails, so a failing check ends the program with a failure status. */
  public class Assert {
    /** `actual` must be strictly equal to `expected`; two NaN match, and numbers closer than 1e-7 match. */
    public static function eq(label:String, expected:*, actual:*):void {
      if (expected === actual) { return; }
      if (typeof actual == "number" && typeof expected == "number") {
        var a:Number = actual;
        var e:Number = expected;
        if (a != a && e != e) { return; }
        if (Math.abs(a - e) < 0.0000001) { return; }
      }
      throw new Error("assertion failed: " + label + ": expected " + expected + ", got " + actual);
    }

    /** `actual` must be true. */
    public static function isTrue(label:String, actual:*):void { eq(label, true, actual); }

    /** `actual` must be false. */
    public static function isFalse(label:String, actual:*):void { eq(label, false, actual); }

    /** `actual` must be null. */
    public static function isNull(label:String, actual:*):void { eq(label, null, actual); }

    /** `run` must throw an error whose text (`toString()`) starts with `prefix`. */
    public static function throws(label:String, prefix:String, run:Function):void {
      var got:String = "no error";
      try { run(); } catch (e:Error) { got = e.toString(); } catch (e:*) { got = String(e); }
      eq(label, prefix, got.substr(0, prefix.length));
    }
  }
}
