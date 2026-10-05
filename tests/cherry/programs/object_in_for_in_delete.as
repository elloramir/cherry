package {

  public class Main {

    public function Main() {
var o:Object = {a:1, b:2}; for (var k:String in o) { delete o[k]; } trace(o.a);
    }
  }
}
