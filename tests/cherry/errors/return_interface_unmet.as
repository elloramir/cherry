package {
interface I {} class A {}
  public class Main {
private function f():I { return new A(); }
    public function Main() {

    }
  }
}

// error: return type 'A' does not match 'I'
