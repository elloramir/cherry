package {
class A { public var x:int; } class B extends A { override public var x:int; }
  public class Main {

    public function Main() {

    }
  }
}

// error: 'x' in class 'B' conflicts with the inherited definition in 'A'
