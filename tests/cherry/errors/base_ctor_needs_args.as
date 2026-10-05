package {
class A { public function A(x:int) {} } class B extends A { public function B() {} }
  public class Main {

    public function Main() {

    }
  }
}

// error: the constructor of 'A' needs arguments: call super(...) in the constructor of 'B'
