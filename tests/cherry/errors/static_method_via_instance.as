package {
class A { public static function s():void {} }
  public class Main {

    public function Main() {
var a:A = new A(); a.s();
    }
  }
}

// error: 's' is static and must be used through the class
