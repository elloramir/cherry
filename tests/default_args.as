package {
  public class C {
    public function C() { }
    public function add(a:Number, b:Number = 10):Number { return a + b; }
  }
  public class Main {
    public function Main() {
      var c:C = new C();
      trace(c.add(5));
      trace(c.add(5, 1));
    }
  }
}
