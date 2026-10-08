package {
  import cherry.math.Matrix4;
  import cherry.test.Assert;

  public class Main {
    private function near(label:String, want:Number, got:Number):void {
      Assert.isTrue(label + " (" + got + ")", Math.abs(want - got) < 0.000001);
    }

    private function point(a:Matrix4, x:Number, y:Number, z:Number):Array {
      var m:Vector.<Number> = a.m;
      return [m[0] * x + m[4] * y + m[8] * z + m[12], m[1] * x + m[5] * y + m[9] * z + m[13], m[2] * x + m[6] * y + m[10] * z + m[14], m[3] * x + m[7] * y + m[11] * z + m[15]];
    }

    public function Main() {
      var m:Matrix4 = new Matrix4();
      Assert.eq("identity", "1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1", m.m.join(","));

      m.translate(10, 20, 30);
      var p:Array = point(m, 1, 2, 3);
      Assert.eq("translate moves a point", "11,22,33", p[0] + "," + p[1] + "," + p[2]);

      m.identity().rotate(Math.PI / 2);
      p = point(m, 1, 0, 0);
      near("a quarter turn sends x to y", 1, p[1]);
      near("and x to 0", 0, p[0]);

      m.identity().translate(100, 0).rotate(Math.PI / 2);
      p = point(m, 1, 0, 0);
      near("rotation applies before the translation", 100, p[0]);
      near("and moves y", 1, p[1]);

      m.identity().scale(2, 3, 4);
      p = point(m, 1, 1, 1);
      Assert.eq("scale", "2,3,4", p[0] + "," + p[1] + "," + p[2]);

      var a:Matrix4 = new Matrix4().translate(5, 0);
      var b:Matrix4 = new Matrix4().scale(2, 2);
      p = point(a.clone().multiply(b), 1, 0, 0);
      near("multiply applies the right one first", 7, p[0]);
      p = point(b.clone().multiply(a), 1, 0, 0);
      near("and not the other way", 12, p[0]);

      m.ortho(0, 800, 600, 0, -1, 1);
      p = point(m, 0, 0, 0);
      near("ortho: the top-left corner is -1", -1, p[0]);
      near("ortho: and +1", 1, p[1]);
      p = point(m, 800, 600, 0);
      near("ortho: the bottom-right corner", 1, p[0]);
      near("ortho: bottom", -1, p[1]);

      m.perspective(Math.PI / 2, 1, 1, 10);
      p = point(m, 0, 0, -1);
      near("perspective: the near plane is -1", -1, p[2] / p[3]);
      p = point(m, 0, 0, -10);
      near("perspective: the far plane is 1", 1, p[2] / p[3]);
      p = point(m, 1, 0, -1);
      near("perspective: a 90 degree field puts the edge at 1", 1, p[0] / p[3]);
    }
  }
}
