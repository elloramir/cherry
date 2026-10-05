package {
class A { public function f():void {} } class B extends A { override protected function f():void {} }
  public class Main {

    public function Main() {

    }
  }
}

// error: 'f' must have the same visibility as the method it overrides
