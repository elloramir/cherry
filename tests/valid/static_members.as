package {
  public class Counter {
    public static const START:int = 10;
    private static var count:int = START;
    public static function next():int { return count++; }
    public static function reset():void { count = START; }
    public function inc():int { return Counter.next(); }
  }
  public class Main { public function Main() { trace(Counter.next(), new Counter().inc(), Counter.START); Counter.reset(); } }
}
