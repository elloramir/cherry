package geo {
  import geo.Dist;

  public class Point {
    public var x:Number;
    public var y:Number;
    public function Point(x:Number, y:Number) { this.x = x; this.y = y; }
    public function dist():Number { return Dist.of(x, y); }
  }
}
