package {
class A { public function set w(v:int):void {} }
  public class Main {

    public function Main() {
var a:A = new A(); trace(a.w);
    }
  }
}

// error: the property 'w' is write-only
