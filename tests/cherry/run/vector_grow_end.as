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
  public class O {
    public var v:int;
    public function O(v:int) { this.v = v; }
  }

  public class Main {
    public function Main() {
      var v:Vector.<Number> = new Vector.<Number>();
      v[0] = 5;
      v[1] = 6;
      v[v.length] = 7;
      if (v.length != 3) throw new Error("length should be 3");
      if (v[0] != 5) throw new Error("v[0] should be 5");
      if (v[1] != 6) throw new Error("v[1] should be 6");
      if (v[2] != 7) throw new Error("v[2] should be 7");
      trace("basic append ok");

      try {
        v[5] = 1;
        throw new Error("no RangeError on v[5] = 1");
      } catch (e:RangeError) {
        trace("v[5] = 1 throws");
      }

      try {
        v[-1] = 1;
        throw new Error("no RangeError on v[-1] = 1");
      } catch (e:RangeError) {
        trace("v[-1] = 1 throws");
      }

      try {
        var x:Number = v[3];
        throw new Error("no RangeError on v[3] read");
      } catch (e:RangeError) {
        trace("v[3] read throws");
      }

      var f:Vector.<Number> = new Vector.<Number>(2, true);
      try {
        f[2] = 1;
        throw new Error("no RangeError on fixed v[2] = 1");
      } catch (e:RangeError) {
        if (f.length != 2) throw new Error("fixed vector length changed");
        trace("fixed vector throws");
      }

      var s:Vector.<String> = new Vector.<String>();
      s[0] = "a" + "b";
      s[1] = "c";
      s[s.length] = "d";
      if (s.length != 3) throw new Error("string vector length should be 3");
      if (s[2] != "d") throw new Error("s[2] should be d");
      if (s[0] != "ab") throw new Error("s[0] should be ab");
      trace("string vector ok");

      var os:Vector.<O> = new Vector.<O>();
      var i:int = 0;
      while (i < 100) {
        os[os.length] = new O(i);
        i += 1;
      }
      if (os.length != 100) throw new Error("object vector length should be 100");
      var sum:int = 0;
      i = 0;
      while (i < os.length) {
        sum += os[i].v;
        i += 1;
      }
      if (sum != 4950) throw new Error("object vector sum should be 4950, got " + sum);
      trace("object vector ok");

      var iv:Vector.<int> = new Vector.<int>();
      iv[0] = 2147483647;
      iv[1] = iv[0] + 1;
      if (iv[1] != -2147483648) throw new Error("int overflow should wrap");
      trace("int overflow ok");

      trace("all tests passed");
    }
  }
}
