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
      var v:Vector.<int> = new <int>[3, 1, 2];
      trace(v.length); trace(v.join("-"));
      v.push(9, 8); trace(v);
      trace(v.pop()); trace(v.shift()); trace(v.unshift(7)); trace(v);
      trace(v.indexOf(2)); trace(v.slice(1, 3)); trace(v.concat(new <int>[100]));
      v.sort(function(a:int, b:int):Number { return a - b; }); trace(v);
      v.reverse(); trace(v);
      trace(v.map(function(x:int, i:int, vec:Vector.<int>):int { return x * 2; }));
      trace(v.filter(function(x:int, i:int, vec:Vector.<int>):Boolean { return x > 2; }));
      var total:int = 0;
      v.forEach(function(x:int, i:int, vec:Vector.<int>):void { total += x; });
      trace(total);
      v.insertAt(1, 55); trace(v); trace(v.removeAt(0)); trace(v);
      var names:Vector.<String> = new <String>["b", "a"];
      names.sort(function(x:String, y:String):Number { return x < y ? -1 : 1; });
      trace(names);
      var sized:Vector.<Number> = new Vector.<Number>(3, true);
      trace(sized.length); trace(sized[0]);
      try { sized.push(1); } catch (e:RangeError) { trace("fixed"); }
      try { trace(v[99]); } catch (e:RangeError) { trace("range"); }
    }
  }
}
