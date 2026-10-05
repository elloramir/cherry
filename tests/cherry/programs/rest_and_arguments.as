package {
  public class Main {
    private function sum(...nums):Number { var t:Number = 0; for (var i:int = 0; i < nums.length; i++) { t += nums[i]; } return t; }
    private function count():int { return arguments.length; }
    private function opt(a:int, b:String = "x", c:Number = 1.5):String { return a + b + c; }
    public function Main() { trace(sum(1, 2, 3), count(1, 2), opt(1), opt(1, "y"), opt(1, "z", 2)); }
  }
}
