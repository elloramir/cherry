package {
class A { public static function f():void {} } class B extends A { override public static function f():void {} }
  public class Main {

    public function Main() {

    }
  }
}

// error: 'override' cannot be used on the static method 'f'
