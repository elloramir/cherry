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
      var a:Array = [1, 2, 3];
      a[-1] = "minus";
      a[-5] = 7;
      if (a.length != 3) { throw new Error("a.length should be 3, got " + a.length); }
      if (a[-1] != "minus") { throw new Error("a[-1] should be 'minus', got " + a[-1]); }
      if (a[-5] != 7) { throw new Error("a[-5] should be 7, got " + a[-5]); }
      if (a[-2] !== undefined) { throw new Error("a[-2] should be undefined, got " + a[-2]); }
      if (a[0] != 1) { throw new Error("a[0] should be 1, got " + a[0]); }

      if (!(-1 in a)) { throw new Error("(-1 in a) should be true"); }
      if (-2 in a) { throw new Error("(-2 in a) should be false"); }
      delete a[-1];
      if (a[-1] !== undefined) { throw new Error("a[-1] should be undefined after delete, got " + a[-1]); }
      if (-1 in a) { throw new Error("(-1 in a) should be false after delete"); }
      if (a[-5] != 7) { throw new Error("a[-5] should still be 7, got " + a[-5]); }

      var b:Array = [1];
      b[-3] = 4.5;
      var x:Number = b[-3];
      if (x != 4.5) { throw new Error("x should be 4.5, got " + x); }
      var y:Number = b[-4];
      if (!isNaN(y)) { throw new Error("y should be NaN, got " + y); }

      a[-1] = "again";
      a[-1] = "twice";
      if (a[-1] != "twice") { throw new Error("a[-1] should be 'twice', got " + a[-1]); }

      a[10] = 1;
      if (a.length != 11) { throw new Error("a.length should be 11, got " + a.length); }
      if (a[5] !== undefined) { throw new Error("a[5] should be undefined, got " + a[5]); }

      trace("ok");
    }
  }
}
