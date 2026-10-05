package {
class A { private var x:int; } class B extends A { public function g():int { return x; } }
  public class Main {

    public function Main() {

    }
  }
}

// error: 'x' is private to class 'A'
