package {
class A { public const X:int = 1; }
  public class Main {

    public function Main() {
var a:A = new A(); a.X = 2;
    }
  }
}

// error: cannot assign to the constant 'X'
