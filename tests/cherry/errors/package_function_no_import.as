package util {
  public function twice(x:int):int { return x * 2; }
}

package {
  public class Main {
    public function Main() {
      trace(twice(2));
    }
  }
}

// error: undefined identifier 'twice'
