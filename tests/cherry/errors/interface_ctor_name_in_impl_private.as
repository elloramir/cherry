package {
interface I { function f():void; } class A implements I { protected function f():void {} }
  public class Main {

    public function Main() {

    }
  }
}

// error: 'f' implements an interface method and must be public and not static
