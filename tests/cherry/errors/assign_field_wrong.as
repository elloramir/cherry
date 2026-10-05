package {
class A { public var n:int; }
  public class Main {

    public function Main() {
var a:A = new A(); a.n = "z";
    }
  }
}

// error: cannot assign 'String' to 'int'
