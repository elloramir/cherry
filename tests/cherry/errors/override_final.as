package {
class A { final public function f():void {} } class B extends A { override public function f():void {} }
  public class Main {

    public function Main() {

    }
  }
}

// error: cannot override the final method 'f' of 'A'
