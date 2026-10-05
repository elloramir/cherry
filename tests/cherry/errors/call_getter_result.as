package {
class A { public function get g():int { return 1; } }
  public class Main {

    public function Main() {
var a:A = new A(); a.g();
    }
  }
}

// error: 'g' is a property of type 'int', not a function
