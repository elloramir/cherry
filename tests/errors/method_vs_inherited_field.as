package {
class A { public var f:int; } class B extends A { public function f():void {} }
  public class Main {

    public function Main() {

    }
  }
}

// error: 'f' conflicts with the inherited variable of 'A'
