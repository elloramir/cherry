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
  public class Flags {
    public static const READ:uint = 1;
    public static const WRITE:uint = 2;
    public static const EXEC:uint = 4;
    public static function describe(f:uint):String {
      var parts:Array = [];
      if (f & READ) parts.push("r");
      if (f & WRITE) parts.push("w");
      if (f & EXEC) parts.push("x");
      return parts.length ? parts.join("") : "-";
    }
  }
  public class Emitter {
    private var handlers:Object = {};
    public function on(name:String, fn:Function):void {
      if (!handlers[name]) { handlers[name] = []; }
      handlers[name].push(fn);
    }
    public function emit(name:String, ...args):int {
      var list:Array = handlers[name];
      if (!list) { return 0; }
      for (var i:int = 0; i < list.length; i++) { list[i].apply(null, args); }
      return list.length;
    }
  }
  public class Stack {
    private var items:Vector.<int> = new Vector.<int>();
    public function push(v:int):void { items.push(v); }
    public function pop():int { return items.pop(); }
    public function get length():int { return items.length; }
    public function peek():int { return items[items.length - 1]; }
  }
  public class Main {
    static const DAYS:Array = ["Mon", "Tue", "Wed"];
    static function fact(n:int):Number { return n <= 1 ? 1 : n * fact(n - 1); }
    public static function main():void {
      trace(Flags.describe(Flags.READ | Flags.EXEC), Flags.describe(0), Flags.describe(7));
      var em:Emitter = new Emitter();
      var total:int = 0;
      em.on("add", function(a:int, b:int):void { total += a + b; });
      em.on("add", function(a:int, b:int):void { total += a * b; });
      trace(em.emit("add", 3, 4), total, em.emit("nothing"));
      var st:Stack = new Stack();
      for (var i:int = 1, j:int = 10; i < 4; i++, j--) { st.push(i * j); }
      trace(st.length, st.peek(), st.pop(), st.pop(), st.length);
      var n:int = 0;
      do { n += 3; } while (n < 10);
      trace(n);
      switch (n) { case 12: trace("twelve"); case 13: trace("fallthrough"); break; default: trace("no"); }
      trace(fact(10), fact(20) > 1e18);
      trace(DAYS.length, DAYS[1], String(DAYS), DAYS.indexOf("Wed"));
      var t0:Number = new Date(2024, 0, 1).getTime(), t1:Number = new Date(2024, 0, 2).getTime();
      trace((t1 - t0) / 3600000);
      var o:Object = {a: 1};
      var copy:Object = JSON.parse(JSON.stringify(o)); copy.a = 2;
      trace(o.a, copy.a);
      var s:String = "";
      for (var k:int = 0; k < 5; k++) { s += k % 2 == 0 ? "e" : "o"; }
      trace(s, s.length, s.toUpperCase(), s.charAt(2), s.substr(1, 3), s.split("o").length);
      trace(0.1 + 0.2 == 0.3, Math.abs(0.1 + 0.2 - 0.3) < 1e-10, 5 / 2, int(5 / 2), 5 % 2, -5 % 3);
      trace(parseInt("42abc"), parseFloat("3.14xyz"), Number("12") + 1, "12" + 1, 12 + "1", "3" * "4");
      trace(isNaN(Number("abc")), Number(null), Number(true), String(null), Boolean(0), Boolean("0"));
    }
  }
}
