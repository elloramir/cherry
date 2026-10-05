package {
class A { public function get r():int { return 1; } }
  public class Main {

    public function Main() {
var a:A = new A(); a.r = 3;
    }
  }
}

// error: the property 'r' is read-only
