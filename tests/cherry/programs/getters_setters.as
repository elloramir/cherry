package {
  public class Temp {
    private var _c:Number = 0;
    public function get celsius():Number { return _c; }
    public function set celsius(v:Number):void { _c = v; }
    public function get fahrenheit():Number { return _c * 9 / 5 + 32; }
    public static function get zero():Temp { return new Temp(); }
  }
  public class Main { public function Main() { var t:Temp = Temp.zero; t.celsius = 100; t.celsius += 1; trace(t.celsius, t.fahrenheit); } }
}
