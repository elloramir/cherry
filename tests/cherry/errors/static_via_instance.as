package {
class A { public static var s:int; }
  public class Main {

    public function Main() {
var a:A = new A(); trace(a.s);
    }
  }
}

// error: 's' is static and must be used through the class
