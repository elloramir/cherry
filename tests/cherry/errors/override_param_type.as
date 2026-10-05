package {
class A { public function f(a:int):void {} } class B extends A { override public function f(a:String):void {} }
  public class Main {

    public function Main() {

    }
  }
}

// error: the signature of 'f' does not match the method it overrides in 'A'
