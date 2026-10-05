package {
class A { public function A(x:int) {} }
  public class Main {

    public function Main() {
new A(new A("s"));
    }
  }
}

// error: argument 1: expected 'int', got 'String'
