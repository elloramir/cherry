package shapes {
  public class Circle {
    private var r:Number;
    public function Circle(r:Number) { this.r = r; }
    public function area():Number { return r * r * 3; }
  }
}
