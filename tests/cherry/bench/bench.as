package {
  import cherry.math.Vec2;

  class P { public var x:Number = 0; public var y:Number = 0; public var n:int = 0;
    public function step(d:Number):void { x += d; y += d * 0.5; n++; }
    public function get len():Number { return x + y; }
    public static function sq(a:Number):Number { return a * a; } }
  class Q extends P { override public function step(d:Number):void { x += d * 2; } }
  class V { public var x:Number; public var y:Number; public var z:Number;
    public function V(x:Number, y:Number, z:Number) { this.x = x; this.y = y; this.z = z; }
    public function add(o:V):V { return new V(x + o.x, y + o.y, z + o.z); } }

  public class Main {
    private function time(name:String, t0:int):void { trace(name + ": " + (int(getTimer() - t0)) + " ms"); }

    public function Main() {
      var t:int; var i:int; var s:Number; var N:int = 3000000;

      t = getTimer(); s = 0; for (i = 0; i < N; i++) { s += i * 2 + 1; } time("int loop 3M", t);
      t = getTimer(); s = 0; for (i = 0; i < N; i++) { s += Math.sqrt(i) * 0.5; } time("Math.sqrt 3M", t);
      t = getTimer(); var p:P = new P(); for (i = 0; i < N; i++) { p.step(1); } time("method call 3M", t);
      t = getTimer(); var q:P = new Q(); for (i = 0; i < N; i++) { q.step(1); } time("virtual call 3M", t);
      t = getTimer(); s = 0; for (i = 0; i < N; i++) { s += P.sq(i); } time("static call 3M", t);
      t = getTimer(); s = 0; for (i = 0; i < N; i++) { s += p.len; } time("getter 3M", t);
      t = getTimer(); for (i = 0; i < N; i++) { p.x = p.x + 1; p.y = p.x; } time("field rw 3M", t);
      var a:Array = []; for (i = 0; i < 1000; i++) { a.push(i); }
      t = getTimer(); s = 0; for (i = 0; i < N; i++) { s += a[i % 1000]; } time("array read 3M", t);
      t = getTimer(); for (i = 0; i < N; i++) { a[i % 1000] = i; } time("array write 3M", t);
      var v:Vector.<Number> = new Vector.<Number>(); for (i = 0; i < 1000; i++) { v.push(i); }
      t = getTimer(); s = 0; for (i = 0; i < N; i++) { s += v[i % 1000]; } time("Vector read 3M", t);
      t = getTimer(); var acc:V = new V(0, 0, 0); var one:V = new V(1, 1, 1); for (i = 0; i < 1000000; i++) { acc = acc.add(one); } time("alloc V.add 1M", t);
      t = getTimer(); var f:Function = function(x:Number):Number { return x + 1; }; s = 0; for (i = 0; i < N; i++) { s = f(s); } time("closure call 3M", t);
      t = getTimer(); var u:* = 0; for (i = 0; i < 1000000; i++) { u = u + 1; } time("untyped add 1M", t);
      t = getTimer(); var d:* = p; for (i = 0; i < 20000; i++) { d.step(1); } time("untyped call 20k", t);
      t = getTimer(); var str:String = ""; for (i = 0; i < 20000; i++) { str += "a"; } time("string concat 20k", t);
      t = getTimer(); var c:int = 0; for (i = 0; i < 1000000; i++) { c += str.charCodeAt(i % 20000); } time("charCodeAt 1M", t);
      t = getTimer(); for (i = 0; i < 300000; i++) { var arr:Array = [i, i + 1]; } time("array literal 300k", t);
      t = getTimer(); var v3:Vec2 = new Vec2(1, 2); for (i = 0; i < 1000000; i++) { v3 = v3.add(v3); v3.x = 1; } time("Vec2 add 1M", t);
    }
  }
}
