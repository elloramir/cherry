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
    public function Main():void {}
    public static function main():void {
      var a:int = 7; var b:int = 3;
      trace(a % b); trace(-a % b); trace(a & 3); trace(a | 8); trace(a ^ 2);
      trace(a << 2); trace(a >> 1); trace(-a >> 1); trace(-a >>> 28); trace(~a);
      var n:Number = 7.5; trace(n % 2);
      var i:int = 2147483647; i = i + 1; trace(i);
      var u:uint = 0; u = u - 1; trace(u);
      trace(int(3.7)); trace(int(-3.7)); trace(uint(2.9));
      var m:int = 10; m %= 4; trace(m); m <<= 3; trace(m); m |= 1; trace(m);
      var x:int = 3.9; trace(x);
      trace((17 % 5) % 3);
      var k:int = 5; k += 2147483647; trace(k);
    }
  }
}
