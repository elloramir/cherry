package {
class A { public static function get g():int { return 1; } }
  public class Main {

    public function Main() {
var a:A = new A(); trace(a.g);
    }
  }
}

// error: 'g' is static and must be used through the class
