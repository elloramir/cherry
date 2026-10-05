package {
class A { public function f():void {} }
  public class Main {

    public function Main() {
var a:A = new A(); a.f = null;
    }
  }
}

// error: cannot assign to the method 'f'
