package {
  import cherry.geom.Vec2;
  import local.Scale;

  public class Main {
    public function Main() {
      var v:Vec2 = new Vec2(1, 2);
      var w:Vec2 = Scale.by(v, 3);
      if (w.x != 3 || w.y != 6) { throw new Error("scale"); }
    }
  }
}
