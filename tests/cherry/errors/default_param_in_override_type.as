package {
class A { public function f(a:int = 1):void {} } class B extends A { override public function f(a:String = "x"):void {} }
  public class Main {

    public function Main() {

    }
  }
}

// error: the signature of 'f' does not match the method it overrides in 'A'
