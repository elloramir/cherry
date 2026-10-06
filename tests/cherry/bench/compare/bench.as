package {
  class P {
    public var x:Number = 0; public var y:Number = 0;
    public function step(d:Number):void { x += d; }
  }
  class V {
    public var x:Number; public var y:Number; public var z:Number;
    public function V(x:Number, y:Number, z:Number) { this.x = x; this.y = y; this.z = z; }
    public function add(o:V):V { return new V(x + o.x, y + o.y, z + o.z); }
  }
  class Particle {
    public var x:Number; public var y:Number; public var vx:Number; public var vy:Number; public var life:int = 100;
    public function Particle(a:Number, b:Number) { x = a; y = b; vx = 1; vy = 0.5; }
    public function update(dt:Number):void { x += vx * dt; y += vy * dt; life--; if (life <= 0) { life = 100; } }
  }

  public class Main {
    private function report(name:String, t0:int, check:Number):void {
      trace(name + "\t" + int(getTimer() - t0) + "\t" + Math.floor(check));
    }

    public function Main() {
      var t:int, i:int, f:int, s:Number, N:int = 3000000;

      t = getTimer(); s = 0; for (i = 0; i < N; i++) { s += i * 2 + 1; } report("int loop", t, s);
      t = getTimer(); s = 0; for (i = 0; i < N; i++) { s += Math.sqrt(i) * 0.5; } report("sqrt", t, s);
      var p:P = new P();
      t = getTimer(); for (i = 0; i < N; i++) { p.step(1); } report("method call", t, p.x);
      t = getTimer(); for (i = 0; i < N; i++) { p.x = p.x + 1; p.y = p.x; } report("field rw", t, p.y);

      var a:Vector.<Number> = new Vector.<Number>(1000, true);
      for (i = 0; i < 1000; i++) { a[i] = i; }
      t = getTimer(); s = 0; for (i = 0; i < N; i++) { s += a[i % 1000]; } report("array read", t, s);
      t = getTimer(); for (i = 0; i < N; i++) { a[i % 1000] = i; } report("array write", t, a[5]);

      var acc:V = new V(0, 0, 0), one:V = new V(1, 1, 1);
      t = getTimer(); for (i = 0; i < 1000000; i++) { acc = acc.add(one); } report("alloc object", t, acc.x);

      var fn:Function = function(x:Number):Number { return x + 1; };
      t = getTimer(); s = 0; for (i = 0; i < N; i++) { s = fn(s); } report("closure call", t, s);

      var str:String = "";
      t = getTimer(); for (i = 0; i < 20000; i++) { str += "a"; } report("string concat", t, str.length);

      var ps:Vector.<Particle> = new Vector.<Particle>();
      for (i = 0; i < 2000; i++) { ps.push(new Particle(i, i * 0.5)); }
      t = getTimer();
      for (f = 0; f < 100; f++) { for (i = 0; i < 2000; i++) { ps[i].update(0.016); } }
      s = 0; for (i = 0; i < 2000; i++) { s += ps[i].x; }
      report("particles", t, s * 1000);

      var n:int = 5000;
      var src:Vector.<Number> = new Vector.<Number>(n * 3, true);
      var dst:Vector.<Number> = new Vector.<Number>(n * 3, true);
      var m:Vector.<Number> = new Vector.<Number>(16, true);
      for (i = 0; i < n * 3; i++) { src[i] = i * 0.01; }
      for (i = 0; i < 16; i++) { m[i] = (i + 1) * 0.125; }
      t = getTimer();
      for (f = 0; f < 100; f++) {
        for (i = 0; i < n; i++) {
          var x:Number = src[i * 3], y:Number = src[i * 3 + 1], z:Number = src[i * 3 + 2];
          dst[i * 3] = m[0] * x + m[4] * y + m[8] * z + m[12];
          dst[i * 3 + 1] = m[1] * x + m[5] * y + m[9] * z + m[13];
          dst[i * 3 + 2] = m[2] * x + m[6] * y + m[10] * z + m[14];
        }
      }
      s = 0; for (i = 0; i < n * 3; i++) { s += dst[i]; }
      report("transform", t, s);

      var cs:Vector.<Particle> = new Vector.<Particle>();
      for (i = 0; i < 300; i++) { cs.push(new Particle(i, i * 0.5)); }
      var hit:int = 0;
      t = getTimer();
      for (f = 0; f < 20; f++) {
        for (i = 0; i < 300; i++) {
          for (var j:int = i + 1; j < 300; j++) {
            var dx:Number = cs[i].x - cs[j].x, dy:Number = cs[i].y - cs[j].y;
            if (dx * dx + dy * dy < 4) { hit++; }
          }
        }
      }
      report("collision", t, hit);
    }
  }
}
