package {
class A { public function f():int { return 1; } } class B extends A { override public function f():String { return ""; } }
  public class Main {

    public function Main() {

    }
  }
}

// error: the signature of 'f' does not match the method it overrides in 'A'
