package {
  public class Point {
    public var x:Number;
    public var y:Number;
    public function Point(px:Number, py:Number) {
      x = px;
      y = py;
    }
    public function sum():Number {
      return x + y;
    }
  }
  public class Main {
    public function Main() {
      var p:Point = new Point(3, 4);
      trace(p.sum());
      p.x = 10;
      trace(p.sum());
    }
  }
}
