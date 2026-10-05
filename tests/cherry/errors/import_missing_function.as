package util {
  public function twice(x:int):int { return x * 2; }
}

package {
  import util.thrice;

  public class Main {
    public function Main() {}
  }
}

// error: the definition 'util.thrice' could not be found
