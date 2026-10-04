package {
  public interface IShape {
    function area():Number;
  }
  public class Circle implements IShape {
    public var r:Number;
    public function Circle(radius:Number) { this.r = radius; }
    public function area():Number { return r * r; }
  }
  public class Main {
    public function Main() {
      var s:IShape = new Circle(5);
      trace(s.area());
    }
  }
}
