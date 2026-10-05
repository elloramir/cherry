package {
class A {} class B {}
  public class Main {

    public function Main() {
var a:A = new B();
    }
  }
}

// error: cannot assign 'B' to 'A'
