package {
class A { private var x:int; }
  public class Main {

    public function Main() {
var a:A = new A(); trace(a.x);
    }
  }
}

// error: 'x' is private to class 'A'
