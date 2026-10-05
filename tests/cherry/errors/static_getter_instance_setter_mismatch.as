package {
class A { public static function get x():int { return 1; } public function set x(v:int):void {} }
  public class Main {

    public function Main() {

    }
  }
}

// error: 'x' is both static and an instance member of 'A'
