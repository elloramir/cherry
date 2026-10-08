package {
  import cherry.math.Matrix;
  import cherry.test.Assert;

  public class Main {
    private function near(label:String, want:Number, got:Number):void {
      Assert.isTrue(label + " (" + got + ")", Math.abs(want - got) < 0.000001);
    }

    public function Main() {
      var m:Matrix = new Matrix();
      Assert.eq("identity keeps a point", 3, m.transformX(3, 4));
      Assert.eq("and the other axis", 4, m.transformY(3, 4));

      m.translate(10, 20);
      Assert.eq("translate moves x", 13, m.transformX(3, 4));
      Assert.eq("translate moves y", 24, m.transformY(3, 4));

      m.identity().rotate(Math.PI / 2);
      near("a quarter turn sends x to y", 1, m.transformY(1, 0));
      near("and leaves nothing on x", 0, m.transformX(1, 0));
      near("and y to minus x", -1, m.transformX(0, 1));

      m.identity().translate(100, 0).rotate(Math.PI / 2);
      near("rotation applies before the translation: x", 100, m.transformX(1, 0));
      near("rotation applies before the translation: y", 1, m.transformY(1, 0));

      m.identity().scale(2, 3);
      Assert.eq("scale x", 2, m.transformX(1, 1));
      Assert.eq("scale y", 3, m.transformY(1, 1));

      var a:Matrix = new Matrix().translate(5, 0);
      var b:Matrix = new Matrix().scale(2, 2);
      Assert.eq("multiply applies the right one first", 7, a.clone().multiply(b).transformX(1, 0));
      Assert.eq("and not the other way", 12, b.clone().multiply(a).transformX(1, 0));

      var c:Matrix = new Matrix().copy(a);
      c.translate(1, 0);
      Assert.eq("copy does not share", 5, a.tx);
      Assert.eq("and the copy moves", 6, c.tx);
    }
  }
}
