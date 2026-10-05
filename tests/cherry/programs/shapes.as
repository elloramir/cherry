package {
  public interface Shape { function area():Number; function get name():String; }
  public class Circle implements Shape {
    private var r:Number;
    public function Circle(r:Number) { this.r = r; }
    public function area():Number { return Math.PI * r * r; }
    public function get name():String { return "circle"; }
  }
  public class Rect implements Shape {
    protected var w:Number; protected var h:Number;
    public function Rect(w:Number, h:Number) { this.w = w; this.h = h; }
    public function area():Number { return w * h; }
    public function get name():String { return "rect"; }
  }
  public class Square extends Rect {
    public function Square(s:Number) { super(s, s); }
    override public function get name():String { return "square"; }
    override public function area():Number { return super.area(); }
  }
  public class Main {
    public function Main() {
      var shapes:Vector.<Shape> = new Vector.<Shape>();
      shapes.push(new Circle(1), new Rect(2, 3), new Square(2));
      var total:Number = 0;
      for each (var s:Shape in shapes) { total += s.area(); trace(s.name); }
      trace(total);
    }
  }
}
