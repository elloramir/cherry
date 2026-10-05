package {
class A {} class B {}
  public class Main {

    public function Main() {
var a:A = new A(); var b:B = B(a);
    }
  }
}

// error: cannot convert 'A' to the unrelated type 'B'
