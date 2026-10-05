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
  public class Foo { public var v:int = 3; }
  public class Main {
    static function f(a:int, b:int = 1):int { return a * b; }
    public static function main():void {
      var x:int, y:int;
      x = y = 5;
      trace(x + y);
      var o:Foo = new Foo;
      trace(o.v);
      trace(typeof(x), void 0);
      trace(f(3), f(3, 4));
      var z:int = (x > 3) ? ((y > 3) ? 1 : 2) : 3;
      trace(z);
      trace(.5 + 5. + 1e-3 + 0xff);
      trace(!!x, ~~7.9, - -3, +"4");
      var n:* = null;
      trace(n == undefined, n === null, 1 == "1", 1 === "1" || false);
      trace([1,2,3].length);
      for (var i:int = 0, k:int = 2; i < k; i++) {}
      trace(i);
      trace(Math.PI.toFixed(3), (12).toString(), 7..toString());
    }
  }
}
