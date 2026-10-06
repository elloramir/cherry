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
  function rdV(v:Vector.<Number>, i:int):Boolean {
    try {
      var x:Number = v[i];
      return false;
    } catch (e:RangeError) {
      return true;
    }
    return false;
  }

  function rdU(v:Vector.<Number>, i:uint):Boolean {
    try {
      var x:Number = v[i];
      return false;
    } catch (e:RangeError) {
      return true;
    }
    return false;
  }

  function rdD(v:Vector.<Number>, d:Number):Boolean {
    try {
      var x:Number = v[d];
      return false;
    } catch (e:RangeError) {
      return true;
    }
    return false;
  }

  function rdM(v:Vector.<Number>, i:int, n:int):Boolean {
    try {
      var x:Number = v[i % n];
      return false;
    } catch (e:RangeError) {
      return true;
    }
    return false;
  }

  function wrV(v:Vector.<Number>, i:int):Boolean {
    try {
      v[i] = 7;
      return false;
    } catch (e:RangeError) {
      return true;
    }
    return false;
  }

  function rdS(f:Vector.<String>, i:int):Boolean {
    try {
      var x:String = f[i];
      return false;
    } catch (e:RangeError) {
      return true;
    }
    return false;
  }

  function wrS(f:Vector.<String>, i:int):Boolean {
    try {
      f[i] = "s";
      return false;
    } catch (e:RangeError) {
      return true;
    }
    return false;
  }

  function wrSU(f:Vector.<String>, i:uint):Boolean {
    try {
      f[i] = "s";
      return false;
    } catch (e:RangeError) {
      return true;
    }
    return false;
  }

  function rdA(a:Array, i:int):* {
    return a[i];
  }

  function rdAU(a:Array, i:uint):* {
    return a[i];
  }

  function wrA(a:Array, i:int):Boolean {
    try {
      a[i] = 7;
      return false;
    } catch (e:RangeError) {
      return true;
    }
    return false;
  }

  public class Main {
    public function Main() {
      var v:Vector.<Number> = new Vector.<Number>();
      v.push(1);
      v.push(2);
      v.push(3);

      var ints:Array = [-1, 0, 2, 3, 4, 2147483647, -2147483648];
      for (var k:int = 0; k < ints.length; k++) {
        trace(ints[k], rdV(v, ints[k]));
      }

      var uints:Array = [0, 2, 3, 4294967295, 3000000000, 2147483648];
      for (k = 0; k < uints.length; k++) {
        trace(uints[k], rdU(v, uints[k]));
      }

      trace(rdD(v, 2), rdD(v, 3), rdD(v, -1), rdD(v, 0));
      trace(rdM(v, -1, 3), rdM(v, -4, 3), rdM(v, 4, 3), rdM(v, -3, 3), rdM(v, 5, 3));

      try {
        trace(v[-1]);
      } catch (e:RangeError) {
        trace(true);
      }
      try {
        trace(v[3]);
      } catch (e:RangeError) {
        trace(true);
      }
      try {
        trace(v[2147483647]);
      } catch (e:RangeError) {
        trace(true);
      }
      trace(v[2], v[0]);

      for (k = 0; k < ints.length; k++) {
        if (ints[k] == 3) {
          continue;
        }
        trace(ints[k], wrV(v, ints[k]));
      }
      trace(v.length, v[0], v[1], v[2]);

      v[0]++;
      v[1] += 5;
      v[2] *= 2;
      trace(v[0], v[1], v[2]);
      var p:Number = v[0]++;
      trace(p, v[0]);
      --v[0];
      trace(v[0]);
      v[1] -= 0.5;
      trace(v[1]);
      trace(v.length);

      var f:Vector.<String> = new Vector.<String>(3, true);
      var sidx:Array = [-1, 0, 2, 3, 4, 2147483647, -2147483648];
      for (k = 0; k < sidx.length; k++) {
        trace(sidx[k], rdS(f, sidx[k]), wrS(f, sidx[k]));
      }
      trace(wrSU(f, 4294967295), wrSU(f, 3), wrSU(f, 1));
      trace(f.length, f[0], f[1], f[2]);
      f[0] += "!";
      f[2] = f[2] + f[1];
      trace(f[0], f[2]);

      var a:Array = [10, 20, 30];
      for (k = 0; k < ints.length; k++) {
        trace(ints[k], rdA(a, ints[k]));
      }
      trace(rdAU(a, 4294967295), rdAU(a, 1), rdAU(a, 3));
      trace(wrA(a, -1), wrA(a, -2147483648), a.length);
      trace(wrA(a, 5), a.length);
      trace(a[3], a[4], a[5]);
      a[5]++;
      trace(a[5]);
      a[5] += 5;
      trace(a[5]);
      a[4]++;
      trace(a[4]);
      a[0]++;
      a[1] += 5;
      a[2] -= 1;
      trace(a[0], a[1], a[2]);
      a[3] = 1;
      a[3]++;
      trace(a[3], a.length);
      var idx:int = 7;
      a[idx] = "z";
      trace(a.length, a[6], a[7]);
      a[idx % 3] = "m";
      trace(a[1]);

      var vi:Vector.<int> = new Vector.<int>(3);
      var vu:Vector.<uint> = new Vector.<uint>(3);
      vi[0] = 2147483648;
      vi[1] = -1;
      vi[2] = 4294967297;
      vu[0] = -1;
      vu[1] = 4294967296;
      vu[2] = 3000000000;
      trace(vi[0], vi[1], vi[2]);
      trace(vu[0], vu[1], vu[2]);

      var x:int = vu[0];
      var y:uint = vi[1];
      trace(x, y);
      x = vu[2];
      trace(x);
      y = vi[0];
      trace(y);

      vi[0]--;
      trace(vi[0]);
      vi[0]++;
      trace(vi[0]);
      vi[1] += 2147483647;
      trace(vi[1]);
      vi[2] += 5;
      trace(vi[2]);
      vu[1]--;
      trace(vu[1]);
      vu[0]++;
      trace(vu[0]);
      vu[2] += 1500000000;
      trace(vu[2]);

      try {
        vi[-1] = 1;
      } catch (e:RangeError) {
        trace(true);
      }
      try {
        trace(vu[3]);
      } catch (e:RangeError) {
        trace(true);
      }
      var bigIdx:uint = 4294967295;
      try {
        trace(vi[bigIdx]);
      } catch (e:RangeError) {
        trace(true);
      }
      var negIdx:int = -2147483648;
      try {
        vu[negIdx] = 1;
      } catch (e:RangeError) {
        trace(true);
      }
      trace(vi.length, vu.length);
    }
  }
}
