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
    public static function main():void {
      var o:Object = {a: 1, b: 2, c: 3};
      var keys:String = "";
      for (var k:String in o) { keys += k; }
      trace(keys);
      var sum:int = 0;
      for each (var v:int in o) { sum += v; }
      trace(sum);
      var arr:Array = [10, 20, 30];
      var total:int = 0;
      for (var i:int in arr) { total += arr[i]; }
      trace(total);
      for each (var x:int in arr) { for each (var y:int in arr) { total += x * y; } }
      trace(total);
      trace("a" in o); trace("z" in o); trace(1 in arr); trace(5 in arr);
      for each (var w:* in [1, 2]) { trace(w); }
    }
  }
}
