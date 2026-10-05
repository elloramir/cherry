package {
class A { public function A(x:int) {} } class B extends A { public function B() { super("s"); } }
  public class Main {

    public function Main() {

    }
  }
}

// error: argument 1: expected 'int', got 'String'
