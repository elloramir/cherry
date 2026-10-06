package {
  class Particle {
    public var x:Number; public var y:Number; public var vx:Number; public var vy:Number; public var life:int;
    public function Particle(x:Number, y:Number) { this.x = x; this.y = y; vx = 1; vy = 0.5; life = 100; }
    public function update(dt:Number):void {
      x += vx * dt; y += vy * dt; vy -= 9.8 * dt;
      if (y < 0) { y = -y; vy = -vy * 0.8; }
      life--;
    }
    public function get alive():Boolean { return life > 0; }
  }

  class Mat4 {
    public var m:Vector.<Number> = new Vector.<Number>(16, true);
    public function Mat4() { m[0] = 1; m[5] = 1; m[10] = 1; m[15] = 1; }
    public function rotY(a:Number):void {
      var c:Number = Math.cos(a), s:Number = Math.sin(a);
      m[0] = c; m[2] = s; m[8] = -s; m[10] = c;
    }
  }

  public class Main {
    private function time(name:String, t0:int):void { trace(name + ": " + int(getTimer() - t0) + " ms"); }
    public function Main() {
      var i:int, f:int;
      var ps:Array = [];
      for (i = 0; i < 2000; i++) { ps.push(new Particle(i, i * 0.5)); }
      var t:int = getTimer();
      for (f = 0; f < 100; f++) {
        for (i = 0; i < ps.length; i++) { var p:Particle = ps[i]; p.update(0.016); if (!p.alive) { p.life = 100; } }
      }
      time("particles 2000 x 100 frames", t);

      var n:int = 5000;
      var src:Vector.<Number> = new Vector.<Number>(n * 3, true);
      var dst:Vector.<Number> = new Vector.<Number>(n * 3, true);
      for (i = 0; i < n * 3; i++) { src[i] = i * 0.01; }
      var mat:Mat4 = new Mat4();
      t = getTimer();
      for (f = 0; f < 100; f++) {
        mat.rotY(f * 0.1);
        var m:Vector.<Number> = mat.m;
        for (i = 0; i < n; i++) {
          var x:Number = src[i * 3], y:Number = src[i * 3 + 1], z:Number = src[i * 3 + 2];
          dst[i * 3] = m[0] * x + m[4] * y + m[8] * z + m[12];
          dst[i * 3 + 1] = m[1] * x + m[5] * y + m[9] * z + m[13];
          dst[i * 3 + 2] = m[2] * x + m[6] * y + m[10] * z + m[14];
        }
      }
      time("transform 5000 verts x 100 frames", t);

      var grid:Array = [];
      for (i = 0; i < 64 * 64; i++) { grid.push(i % 7); }
      t = getTimer(); var cnt:int = 0;
      for (f = 0; f < 100; f++) { for (i = 0; i < 64 * 64; i++) { if (grid[i] == 3) { cnt++; } } }
      time("grid scan 64x64 x 100", t);

      t = getTimer(); var hit:int = 0;
      for (f = 0; f < 20; f++) { for (i = 0; i < 300; i++) { for (var j:int = i + 1; j < 300; j++) {
        var a:Particle = ps[i], b:Particle = ps[j]; var dx:Number = a.x - b.x, dy:Number = a.y - b.y;
        if (dx * dx + dy * dy < 4) { hit++; } } } }
      time("collision 300^2/2 x 20", t);
    }
  }
}
