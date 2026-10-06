package {
  import geo.Point;
  import util.math.Sum;

  public class Main {
    public function Main() {
      var p:Point = new Point(3, 4);
      if (p.dist() != 5) { throw new Error("dist " + p.dist()); }
      if (Sum.of(2, 3) != 5) { throw new Error("sum"); }
    }
  }
}
