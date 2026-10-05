package {
class A { private function f():void {} }
  public class Main {

    public function Main() {
var a:A = new A(); a.f();
    }
  }
}

// error: 'f' is private to class 'A'
