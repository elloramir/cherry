package {
  public class Box<T> {
    public var value:T;
    public function Box(v:T) { value = v; }
    public function getValue():T { return value; }
  }
  public class Main {
    public function Main() {
      var b:Box.<Number> = new Box.<Number>(5);
      trace(b.getValue());
      var s:Box.<String> = new Box.<String>("hi");
      trace(s.getValue());
    }
  }
}
