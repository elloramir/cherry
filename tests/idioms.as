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
  public interface IShape { function area():Number; function get name():String; }
  public interface IScalable { function scale(f:Number):void; }
  public class Shape implements IShape, IScalable {
    protected var _name:String;
    public static const SIDES:int = 0;
    public static var created:int = 0;
    public function Shape(n:String = "shape") { _name = n; created++; }
    public function area():Number { return 0; }
    public function get name():String { return _name; }
    public function scale(f:Number):void {}
    public function toString():String { return "[" + _name + " " + area() + "]"; }
  }
  public class Rect extends Shape {
    private var w:Number; private var h:Number;
    public function Rect(w:Number, h:Number) { super("rect"); this.w = w; this.h = h; }
    override public function area():Number { return w * h; }
    override public function scale(f:Number):void { w *= f; h *= f; }
    override public function toString():String { return "Rect:" + super.toString(); }
  }
  public class Main {
    public static function describe(x:*):String {
      switch (typeof x) {
        case "number": return "num";
        case "string": return "str";
        case "boolean": return "bool";
        default: return "obj";
      }
    }
    public static function main():void {
      var shapes:Array = [new Rect(2, 3), new Shape()];
      var total:Number = 0;
      for each (var s:IShape in shapes) { total += s.area(); trace(s.name + " " + s); }
      trace(total); trace(Shape.created); trace(Shape.SIDES);
      (shapes[0] as IScalable).scale(2); trace(shapes[0].area());
      trace(describe(1) + describe("a") + describe(true) + describe(null) + describe(shapes));
      var handlers:Array = [];
      handlers.push(function(x:int):void { trace("h1 " + x); });
      handlers.push(function(x:int):void { trace("h2 " + x * 2); });
      for each (var h:Function in handlers) { h(21); }
      var counts:Object = {};
      var words:Array = "a b a c b a".split(" ");
      for each (var w:String in words) { counts[w] = (counts[w] == null ? 0 : counts[w]) + 1; }
      trace(counts.a + " " + counts.b + " " + counts.c);
      var q:Array = [3, 1, 2]; q.length = 0; q[q.length] = 9; trace(q);
      trace(Number("3.5") + int("7") + uint("2")); trace(Boolean("") + "|" + Boolean("x"));
      var u:* = undefined; trace(u == null);
      trace(isNaN(parseInt("zz"))); trace(parseInt("0x1F")); trace(parseFloat("2.5e1x"));
      var fib:Function = function(n:int):int { return n < 2 ? n : fib(n - 1) + fib(n - 2); };
      trace(fib(15));
    }
  }
}
