package {
class A {}
  public class Main {

    public function Main() {
var a:A = new A(); var c:* = a[0];
    }
  }
}

// error: indexing requires a get method
