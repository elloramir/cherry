package {
class A { private static var s:int; }
  public class Main {

    public function Main() {
trace(A.s);
    }
  }
}

// error: 's' is private to class 'A'
