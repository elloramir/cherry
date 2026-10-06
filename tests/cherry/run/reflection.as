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
  public class Point { public var x:Number = 1; public var y:Number = 2; private var secret:int = 9; public var label:String = "p"; }
  public class Point3 extends Point { public var z:Number = 3; }
  public class Main {
    public function Main():void {
      var p:Point3 = new Point3();
      var any:* = p;
      trace(any.x); trace(any["z"]); trace(any.label);
      any.x = 10; any["label"] = "moved"; trace(p.x); trace(p.label);
      for (var k:String in p) { trace(k); }
      trace(JSON.stringify(p));
      var items:Array = [new Point(), new Point()];
      items[0].x = 5;
      items.sortOn("x", Array.NUMERIC | Array.DESCENDING);
      trace(items[0].x);
      try { trace(any.secret); } catch (e:ReferenceError) { trace("private"); }
    }
  }
}
