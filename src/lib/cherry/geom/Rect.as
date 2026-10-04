package cherry.geom {
  public class Rect {
    public var x:Number;
    public var y:Number;
    public var width:Number;
    public var height:Number;

    public function Rect(x:Number = 0, y:Number = 0, width:Number = 0, height:Number = 0) {
      this.x = x;
      this.y = y;
      this.width = width;
      this.height = height;
    }

    public function getRight():Number {
      return x + width;
    }

    public function getBottom():Number {
      return y + height;
    }

    public function contains(px:Number, py:Number):Boolean {
      return px >= x && px < x + width && py >= y && py < y + height;
    }

    public function intersects(o:Rect):Boolean {
      return !(o.x >= x + width || o.x + o.width <= x ||
               o.y >= y + height || o.y + o.height <= y);
    }
  }
}
