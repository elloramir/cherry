package {
class A { protected var x:int; }
  public class Main {

    public function Main() {
var a:A = new A(); trace(a.x);
    }
  }
}

// error: 'x' is protected in class 'A'
