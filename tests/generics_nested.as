package {
  public class Box<T> {
    public var value:T;
    public function Box(v:T) { value = v; }
    public function getValue():T { return value; }
  }
  public class Main {
    public function Main() {
      var inner:Box.<Number> = new Box.<Number>(7);
      var outer:Box.<Box.<Number>> = new Box.<Box.<Number>>(inner);
      trace(outer.getValue().getValue());
    }
  }
}
