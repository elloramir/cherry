package {
class A { protected function f():void {} }
  public class Main {

    public function Main() {
var a:A = new A(); a.f();
    }
  }
}

// error: 'f' is protected in class 'A'
