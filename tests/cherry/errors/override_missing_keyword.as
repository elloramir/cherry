package {
class A { public function f():void {} } class B extends A { public function f():void {} }
  public class Main {

    public function Main() {

    }
  }
}

// error: 'f' overrides a method of 'A' and must be marked 'override'
