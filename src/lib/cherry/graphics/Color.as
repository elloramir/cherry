package cherry.graphics {
  import cherry.gpu.GPU;

  public class Color {
    public var r:Number;
    public var g:Number;
    public var b:Number;
    public var a:Number;

    public function Color(r:Number = 1, g:Number = 1, b:Number = 1, a:Number = 1) {
      this.r = r;
      this.g = g;
      this.b = b;
      this.a = a;
    }

    public function set(r:Number, g:Number, b:Number, a:Number = 1):Color {
      this.r = r;
      this.g = g;
      this.b = b;
      this.a = a;
      return this;
    }

    public function apply():void {
      GPU.color4f(r, g, b, a);
    }
  }
}
