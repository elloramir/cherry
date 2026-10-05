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
      var a:Array = new Array(3, 1, 2);
      trace(a.join("-")); trace(a.length);
      a.sort(); trace(a);
      a.reverse(); trace(a.toString());
      trace(a.push(9, 8)); trace(a.pop()); trace(a.shift()); trace(a.unshift(7, 6)); trace(a);
      trace(a.indexOf(1)); trace(a.indexOf(100)); trace(a.lastIndexOf(2));
      var s:Array = a.slice(1, 3); trace(s);
      var c:Array = a.concat([100, 200], 300); trace(c);
      var r:Array = c.splice(1, 2, "x", "y", "z"); trace(r); trace(c);
      var nums:Array = [5, 3, 10, 1];
      nums.sort(Array.NUMERIC); trace(nums);
      nums.sort(function(x:*, y:*):Number { return y - x; }); trace(nums);
      trace([1, 2, 3].map(function(v:*, i:int, arr:Array):* { return v * 2; }));
      trace([1, 2, 3, 4].filter(function(v:*, i:int, arr:Array):Boolean { return v % 2 == 0; }));
      var total:int = 0;
      [1, 2, 3].forEach(function(v:*, i:int, arr:Array):void { total += v; });
      trace(total);
      trace([1, 2, 3].some(function(v:*, i:int, arr:Array):Boolean { return v > 2; }));
      trace([1, 2, 3].every(function(v:*, i:int, arr:Array):Boolean { return v > 2; }));
      var big:Array = new Array(4); trace(big.length);
      var single:Array = new Array("only"); trace(single.length);
      var nested:Array = [[1, 2], [3]]; trace(nested.length); trace(nested[0][1]);
      var words:Array = ["pear", "Apple", "fig"]; words.sort(); trace(words);
      words.sort(Array.CASEINSENSITIVE); trace(words);
    }
  }
}
