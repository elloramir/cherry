package cherry.geom {
  public class Vec2 {
    public var x:Number;
    public var y:Number;

    public function Vec2(x:Number = 0, y:Number = 0) {
      this.x = x;
      this.y = y;
    }

    public function set(x:Number, y:Number):Vec2 {
      this.x = x;
      this.y = y;
      return this;
    }

    public function clone():Vec2 {
      return new Vec2(x, y);
    }

    public function add(o:Vec2):Vec2 {
      return new Vec2(x + o.x, y + o.y);
    }

    public function sub(o:Vec2):Vec2 {
      return new Vec2(x - o.x, y - o.y);
    }

    public function scale(s:Number):Vec2 {
      return new Vec2(x * s, y * s);
    }

    public function dot(o:Vec2):Number {
      return x * o.x + y * o.y;
    }

    public function length():Number {
      return Math.sqrt(x * x + y * y);
    }

    public function distance(o:Vec2):Number {
      var dx:Number = x - o.x;
      var dy:Number = y - o.y;
      return Math.sqrt(dx * dx + dy * dy);
    }

    public function normalize():Vec2 {
      var len:Number = length();
      if (len == 0) { return new Vec2(0, 0); }
      return new Vec2(x / len, y / len);
    }

    public function toString():String {
      return "(" + x + ", " + y + ")";
    }
  }
}
