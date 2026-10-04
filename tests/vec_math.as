package {
  public class Vec2 {
    public var x:Number;
    public var y:Number;
    public function Vec2(px:Number, py:Number) { x = px; y = py; }
    public function add(o:Vec2):Vec2 { return new Vec2(x + o.x, y + o.y); }
  }
  public class Main {
    public function Main() {
      var a:Vec2 = new Vec2(3, 4);
      var b:Vec2 = new Vec2(1, 2);
      var c:Vec2 = a.add(b);
      trace(c.x + "," + c.y);
      var i:int = 0;
      while (i < 3) { trace(i); i += 1; }
    }
  }
}
