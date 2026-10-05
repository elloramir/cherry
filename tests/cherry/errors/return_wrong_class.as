package {
class A {} class B {}
  public class Main {
private function f():A { return new B(); }
    public function Main() {

    }
  }
}

// error: return type 'B' does not match 'A'
