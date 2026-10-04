package {
  public class Box {
    private var _v:Number;
    public function Box(v:Number) { _v = v; }
    public function get value():Number { return _v; }
    public function set value(v:Number):void { _v = v * 2; }
  }
  public class Main {
    public function Main() {
      var b:Box = new Box(5);
      trace(b.value);
      b.value = 10;
      trace(b.value);
    }
  }
}
