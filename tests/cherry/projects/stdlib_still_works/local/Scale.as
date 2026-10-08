package local {
  import cherry.math.Vec2;

  public class Scale {
    public static function by(v:Vec2, k:Number):Vec2 { return new Vec2(v.x * k, v.y * k); }
  }
}
