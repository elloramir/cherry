package {
  public class Counter {
    public var n:int = 0;
    public function bump():int { n += 1; return n; }
    public function maker():Function { return function():int { return bump(); }; }
  }

  public class Main {
    private function adder(base:int):Function {
      var label:String = "a" + base;
      return function(x:int):String { return label + ":" + (base + x); };
    }

    private function work(rounds:int):int {
      var total:int = 0;
      for (var i:int = 0; i < rounds; i++) {
        var f:Function = adder(i);
        total += f(1).length;
        var c:Counter = new Counter();
        var m:Function = c.maker();
        total += m() + m();
        var fs:Array = [];
        for (var j:int = 0; j < 3; j++) { var k:int = j; fs.push(function():int { return k + i; }); }
        total += fs[0]() + fs[2]();
        var done:int = 0;
        [1, 2, 3].forEach(function(v:*, ix:int, a:Array):void { done += v; });
        total += done;
        var g:Function = c.bump;
        total += g();
      }
      return total;
    }

    private function top():int { return mem_load_i32(8); }

    public function Main() {
      work(100);
      var before:int = top();
      var a:int = work(10000);
      var growth:int = top() - before;
      if (growth >= 65536) { throw new Error("leak " + growth); }
      trace(a, "bounded");
    }
  }
}
