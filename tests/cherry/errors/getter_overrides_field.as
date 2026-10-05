package {
class A { public var x:int; } class B extends A { override public function get x():int { return 1; } }
  public class Main {

    public function Main() {

    }
  }
}

// error: 'x' conflicts with the inherited variable of 'A'
