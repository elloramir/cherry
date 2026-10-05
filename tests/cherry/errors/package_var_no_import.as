package util {
  public var counter:int = 0;
}

package {
  public class Main {
    public function Main() {
      counter += 1;
    }
  }
}

// error: undefined identifier 'counter'
