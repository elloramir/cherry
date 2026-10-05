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
  public class Counter {
    public var n:int = 0;
    public function inc():void { n++; }
    public function makeAdder(k:int):Function {
      return function(x:int):int { return x + k + n; };
    }
  }
  public class Main {
    public function Main():void {
      var f:Function = function(a:int):int { return a + 1; };
      trace(f(2));
      var base:int = 10;
      var add:Function = function(x:int):int { base += x; return base; };
      trace(add(5)); trace(add(5)); trace(base);
      function twice(x:int):int { return x * 2; }
      trace(twice(21));
      var c:Counter = new Counter();
      var g:Function = c.makeAdder(100);
      c.inc();
      trace(g(1));
      var h:Function = c.inc;
      h(); h();
      trace(c.n);
      var mk:Function = function(k:int):Function { return function():int { return k * 3; }; };
      trace(mk(7)());
      var fs:Array = [];
      var i:int = 0;
      while (i < 3) { var j:int = i; fs.push(function():int { return j; }); i++; }
      trace(fs[0]()); 
      var s:String = "x";
      var sf:Function = function(t:String):String { s = s + t; return s; };
      sf("y"); trace(sf("z"));
      var opt:Function = function(a:int, b:int = 5):int { return a + b; };
      trace(opt(1)); trace(opt(1, 2));
      trace((function():String { return "iife"; })());
    }
  }
}
