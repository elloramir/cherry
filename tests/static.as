package {
  public class Counter {
    public static var count:int = 0;
    public static function inc():void { count += 1; }
    public function Counter() { }
  }
  public class Main {
    public function Main() {
      Counter.inc();
      Counter.inc();
      Counter.inc();
      trace(Counter.count);
    }
  }
}
