package {
class A {}
  public class Main {

    public function Main() {
var a:A = new A(); a.nope = 1;
    }
  }
}

// error: cannot assign to unknown property 'nope'
