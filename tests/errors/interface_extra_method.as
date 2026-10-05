package {
interface I { function f():void; }
  public class Main {

    public function Main() {
var i:I = null; i.g();
    }
  }
}

// error: unknown method 'g'
