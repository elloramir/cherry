package {
class A {} class B extends A { public function f():void { trace(super.nope); } }
  public class Main {

    public function Main() {

    }
  }
}

// error: the superclass has no member 'nope'
