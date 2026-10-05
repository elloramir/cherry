package {
class A { public var v:int = 3; public function get():Function { return function():int { return v; }; } }
  public class Main {

    public function Main() {
trace(new A().get()());
    }
  }
}
