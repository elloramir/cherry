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
      var i:int;
      var j:int;
      var n:int = 5;
      var sum:int = 0;
      var cnt:int = 0;

      for (i = 0; i < n; i++) {
        sum += i;
      }
      trace(sum, i);

      cnt = 0;
      for (i = 0; i < 7; i++) {
        cnt++;
      }
      trace(cnt, i);

      var un:uint = 4;
      cnt = 0;
      for (i = 0; i < un; i++) {
        cnt++;
      }
      trace(cnt, i);

      var arr:Array = [1, 2, 3];
      sum = 0;
      for (i = 0; i < arr.length; i++) {
        sum += arr[i];
      }
      trace(sum, i);

      var nm:Number = 3.5;
      cnt = 0;
      for (i = 0; i < nm; i++) {
        cnt++;
      }
      trace(cnt, i);

      cnt = 0;
      for (i = 0; i < 10; i++) {
        i += 2;
        cnt++;
      }
      trace(cnt, i);

      var once:Boolean = false;
      cnt = 0;
      for (i = 0; i < 5; i++) {
        if (i == 2 && !once) {
          once = true;
          i--;
        }
        cnt++;
      }
      trace(cnt, i);

      n = 5;
      cnt = 0;
      for (i = 0; i < n; i++) {
        if (i == 1) {
          n = 3;
        }
        cnt++;
      }
      trace(cnt, i, n);

      n = 2;
      cnt = 0;
      for (i = 0; i < n; i++) {
        if (n < 6) {
          n++;
        }
        cnt++;
      }
      trace(cnt, i, n);

      cnt = 0;
      sum = 0;
      for (i = 0; i < 4; i++) {
        for (j = 0; j < i; j++) {
          cnt++;
        }
      }
      trace(cnt, i, j);

      for (i = 0; i < 4; i++) {
        for (j = 0; j < 4; j++) {
          sum += i * j;
        }
      }
      trace(sum);

      n = 0;
      cnt = 0;
      for (i = n - 1; i >= 0; i--) {
        cnt++;
      }
      trace(cnt, i);

      n = 4;
      sum = 0;
      for (i = n - 1; i >= 0; i--) {
        sum += i;
      }
      trace(sum, i);

      for (i = arr.length - 1; i >= 0; i--) {
        trace(arr[i]);
      }

      var k:uint;
      cnt = 0;
      sum = 0;
      for (k = 5; k > 0; k--) {
        cnt++;
        sum += k;
      }
      trace(cnt, sum, k);

      k = 3;
      while (k > 0) {
        k--;
      }
      trace(k);

      i = 5;
      cnt = 0;
      while (i != 0) {
        i--;
        cnt++;
      }
      trace(cnt, i);

      i = -3;
      cnt = 0;
      while (i != 0) {
        i++;
        cnt++;
      }
      trace(cnt, i);

      i = 2147483645;
      cnt = 0;
      while (i != -2147483648) {
        i++;
        cnt++;
      }
      trace(cnt, i);

      k = 4294967293;
      cnt = 0;
      while (k != 0) {
        k++;
        cnt++;
      }
      trace(cnt, k);

      cnt = 0;
      for (i = 2147483644; i < 2147483647; i++) {
        cnt++;
      }
      trace(cnt, i);

      var tot:Number = 0;
      var wrapped:int = 0;
      for (i = 0; i < 100000; i++) {
        tot += i;
        wrapped += i;
      }
      trace(tot, wrapped);

      sum = 0;
      for (i = 0; i < 10; i++) {
        if (i % 2 == 0) {
          continue;
        }
        if (i > 7) {
          break;
        }
        sum += i;
      }
      trace(sum, i);

      cnt = 0;
      for (i = 10; i > 0; i -= 3) {
        cnt++;
      }
      trace(cnt, i);

      var v:Vector.<int> = new Vector.<int>(10);
      for (i = 0; i < 10; i++) {
        v[i] = i * i;
      }
      sum = 0;
      for (i = 0; i < v.length; i++) {
        sum += v[i];
      }
      trace(sum, v[9]);

      var fns:Array = [];
      for (i = 0; i < 3; i++) {
        var q:int = i * 10;
        fns.push(function():int { return q; });
      }
      trace(fns[0](), fns[1](), fns[2]());

      var c:int = 0;
      var bump:Function = function():void { c++; };
      for (c = 0; c < 5; c++) {
        if (c == 2) {
          bump();
        }
      }
      trace(c);
    }
  }
}
