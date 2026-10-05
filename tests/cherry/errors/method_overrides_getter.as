package {
class A { public function get x():int { return 1; } } class B extends A { override public function x():int { return 1; } }
  public class Main {

    public function Main() {

    }
  }
}

// error: 'x' is marked override but does not override anything
