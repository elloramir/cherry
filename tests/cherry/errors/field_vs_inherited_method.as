package {
class A { public function f():void {} } class B extends A { public var f:int; }
  public class Main {

    public function Main() {

    }
  }
}

// error: 'f' in class 'B' conflicts with the inherited method of 'A'
