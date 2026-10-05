package {
class A {}
  public class Main {

    public function Main() {
var a:A = new A(); var b:* = new a();
    }
  }
}

// error: undefined type 'a'
