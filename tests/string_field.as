package {
  public class P {
    public var name:String;
    public function P(n:String) { name = n; }
    public function title():String { return name; }
  }
  public class Main {
    public function Main() {
      var p:P = new P("hello");
      trace(p.title());
    }
  }
}
