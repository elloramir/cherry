package {

  public class Main {
private function g():int { return 1; } private function f(a:int = g()):void {}
    public function Main() {

    }
  }
}

// error: the default value of 'a' must be a constant
