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
  import cherry.collections.Dictionary;

  public class Node2 { public var next:Node2; public var v:int; public function Node2(v:int) { this.v = v; } }
  public class Main {
    public static function main():void {
      var total:Number = 0;
      for (var i:int = 0; i < 3000; i++) {
        var a:Array = [i, "s" + i, {k: i}, [i, i + 1]];
        var f:Function = function(x:int):int { return x + a.length; };
        total += f(i) + a[3][1];
        var n:Node2 = new Node2(i); n.next = new Node2(i + 1);
        total += n.next.v;
        var d:Dictionary = new Dictionary(); d.set("a", i); total += d.get("a");
        var s:String = JSON.stringify({x: i, y: [1, 2, 3]}); total += s.length;
        var m:Array = s.match(/\d+/g); total += m.length;
      }
      trace(total);
    }
  }
}
