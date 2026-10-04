package {
  public class Main {
    public function Main() {
      var a:Array = [10, 20, 30];
      var sum:Number = 0;
      for each (var x:Number in a) { sum += x; }
      trace(sum);
      for each (var v:* in ["a", "b"]) { trace(v); }
    }
  }
}
