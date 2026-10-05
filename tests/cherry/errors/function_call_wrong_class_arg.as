package {
class A {} class B {}
  public class Main {
private function f(a:A):void {}
    public function Main() {
f(new B());
    }
  }
}

// error: argument 1: expected 'A', got 'B'
