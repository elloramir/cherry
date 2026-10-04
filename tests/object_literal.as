package {
  public class Main {
    public function Main() {
      var o:Object = { a: 1, b: "hi", c: true };
      trace(o.a);
      trace(o.b);
      trace(o.c);
      o.a = 42;
      trace(o.a);
      trace(o.hasKey("b"));
      trace(o.hasKey("z"));
    }
  }
}
