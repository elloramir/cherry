package {
class A { public function g():void {} } class B extends A { public static function f():void { super.g(); } }
  public class Main {

    public function Main() {

    }
  }
}

// error: 'super' can only be used in the methods of a class
