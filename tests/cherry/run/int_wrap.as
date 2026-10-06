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
  class Box {
    public var tag:String = "t";
    public var count:int = 0;
    public var d:Number = 1.5;
    public var u:uint = 0;
    public var flag:Boolean = true;
  }

  function incP(p:int):int {
    p++;
    return p;
  }

  function decU(p:uint):uint {
    p--;
    return p;
  }

  function takeInt(p:int):int {
    return p;
  }

  function takeUint(p:uint):uint {
    return p;
  }

  function addInts(a:int, b:int):int {
    return a + b;
  }

  public class Main {
    public function Main() {
      var i:int = 2147483647;
      i++;
      trace(i);
      i = -2147483648;
      i--;
      trace(i);
      var u:uint = 0;
      u--;
      trace(u);
      u = 4294967295;
      u++;
      trace(u);

      i = 5;
      i = i * 3;
      trace(i);
      i = 1000000;
      i = i * 3000;
      trace(i);
      i = 65536;
      i = i * 65536 * 65536;
      trace(i);
      i = 123456789;
      i = i * 65536;
      trace(i);

      var a:int = 2147483647;
      var b:int = 2147483647;
      var s:int = a + b;
      var n:Number = a + b;
      trace(s);
      trace(n);
      n = a + 1;
      trace(n);

      i = 10;
      i += 5;
      i -= 20;
      trace(i);
      i = 2147483647;
      i += 10;
      trace(i);
      i = -2147483648;
      i -= 1;
      trace(i);

      var o:Box = new Box();
      o.count += 2147483647;
      trace(o.count);
      o.count += 2147483647;
      trace(o.count);
      o.count = 2147483648;
      trace(o.count);
      o.count--;
      trace(o.count);
      o.u = -1;
      trace(o.u);
      o.u++;
      trace(o.u);
      o.u -= 1;
      trace(o.u);
      o.u += 2;
      trace(o.u);
      trace(o.tag, o.d, o.flag);

      u = 5;
      trace(u > -1);
      u = 4294967295;
      trace(u > -1);
      trace(u > 0);
      trace(u < 5);
      var big:uint = 3000000000;
      var neg:int = -1;
      var u2:uint = 1;
      trace(neg < big);
      trace(big > neg);
      trace(neg > big);
      trace(big > 2147483647);
      trace(big > u2);
      trace(u2 < big);
      trace(big < 0);
      trace(big >= 0);
      trace(neg < 0);
      trace(neg < u2);

      trace(-7 % 3);
      trace(7 % -3);
      i = -12345;
      var r:int = i % 1000;
      trace(r);
      i = -2147483648;
      r = i % 10;
      trace(r);
      r = -7 % 3;
      trace(r);
      i = 12345;
      r = i % -1000;
      trace(r);

      trace(1 << 31);
      trace(1 << 32);
      trace(1 << 33);
      trace(5 >> 33);
      trace(-1 >> 1);
      trace(-1 >>> 1);
      trace(-8 >> 1);
      trace(-8 >>> 28);
      var x:int = -5;
      var uu:uint = x >>> 0;
      trace(uu);
      trace(x >>> 0);
      s = 1 << 31;
      trace(s >> 31);
      trace(s >>> 31);
      trace(~5);
      trace(~0);
      var m:uint = ~5;
      trace(m);

      i = -2147483648;
      var ni:int = -i;
      var nn:Number = -i;
      trace(ni);
      trace(nn);
      i = 7;
      ni = -i;
      trace(ni);

      trace(int(3.9));
      trace(int(-3.9));
      trace(uint(-1));
      trace(int(4294967295));
      trace(uint(3000000000) + 1);
      trace(int(2147483648));
      trace(uint(-3.5));
      trace(int(10000000000));

      trace(incP(2147483647));
      trace(decU(0));
      trace(takeInt(4294967297));
      trace(takeUint(-1));
      trace(addInts(2147483647, 1));

      var c:int = 0;
      var f:Function = function():void {
        c++;
      };
      f();
      f();
      c++;
      trace(c);
      c = 2147483647;
      f();
      trace(c);
      c--;
      trace(c);
    }
  }
}
