package {
  import cherry.geom.Vec2;
  import cherry.geom.Rect;
  public class Main {
    public function Main() {
      var v:Vec2 = new Vec2(3, 4);
      trace(v.length());
      trace(v.add(new Vec2(1, 1)).x);
      trace(v.normalize().x);
      trace(v.dot(new Vec2(1, 0)));
      trace(v.toString());
      var r:Rect = new Rect(0, 0, 100, 100);
      trace(r.contains(50, 50));
      trace(r.contains(200, 50));
      trace(r.getRight());
    }
  }
}
