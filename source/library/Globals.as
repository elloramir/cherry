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
  /** True when `n` is NaN. */
  public function isNaN(n:Number):Boolean {
    return n != n;
  }

  /** True when `n` is neither NaN nor infinite. */
  public function isFinite(n:Number):Boolean {
    return n - n == 0;
  }

  /** Milliseconds elapsed since the program started. */
  public native function getTimer():int;

  /** Raised by compiled code when a member of a null reference is used. */
  public function __nullRef():void {
    throw new TypeError("Cannot access a property or method of a null object reference.");
  }

  /** What a call on a value that is not a function does: null and undefined are not objects, anything else is not callable. */
  public function __notCallable(f:*):void {
    if (f == null) { throw new TypeError("Cannot access a property or method of a null object reference."); }
    throw new TypeError("Error #1006: value is not a function.", 1006);
  }

  /** Function.apply: calls `f` with the elements of `args` (at most 10). */
  public function __apply(f:Function, args:*):* {
    var a:Array = args is Array ? args : new Array();
    var n:int = a.length;
    if (n == 0) { return f(); }
    if (n == 1) { return f(a[0]); }
    if (n == 2) { return f(a[0], a[1]); }
    if (n == 3) { return f(a[0], a[1], a[2]); }
    if (n == 4) { return f(a[0], a[1], a[2], a[3]); }
    if (n == 5) { return f(a[0], a[1], a[2], a[3], a[4]); }
    if (n == 6) { return f(a[0], a[1], a[2], a[3], a[4], a[5]); }
    if (n == 7) { return f(a[0], a[1], a[2], a[3], a[4], a[5], a[6]); }
    if (n == 8) { return f(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7]); }
    if (n == 9) { return f(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8]); }
    return f(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9]);
  }

  /** Builds the ...rest array of a function value call: the arguments from `start` up to `argc`. */
  public function __rest(start:int, argc:int, a0:*, a1:*, a2:*, a3:*, a4:*, a5:*, a6:*, a7:*, a8:*, a9:*):Array {
    var out:Array = new Array();
    if (start <= 0 && argc > 0) { out.__push(a0); }
    if (start <= 1 && argc > 1) { out.__push(a1); }
    if (start <= 2 && argc > 2) { out.__push(a2); }
    if (start <= 3 && argc > 3) { out.__push(a3); }
    if (start <= 4 && argc > 4) { out.__push(a4); }
    if (start <= 5 && argc > 5) { out.__push(a5); }
    if (start <= 6 && argc > 6) { out.__push(a6); }
    if (start <= 7 && argc > 7) { out.__push(a7); }
    if (start <= 8 && argc > 8) { out.__push(a8); }
    if (start <= 9 && argc > 9) { out.__push(a9); }
    return out;
  }
}
