package shapes {
  public class Rect {
    private var w:Number;
    private var h:Number;
    public function Rect(w:Number, h:Number) { this.w = w; this.h = h; }
    public function area():Number { return w * h; }
  }
}
