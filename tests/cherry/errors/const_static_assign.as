package {
class A { public static const X:int = 1; }
  public class Main {

    public function Main() {
A.X = 2;
    }
  }
}

// error: cannot assign to the constant 'X'
