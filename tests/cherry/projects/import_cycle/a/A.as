package a {
  import b.B;

  public class A {
    public function name():String { return "A"; }
    public function other():String { return new B().name(); }
  }
}
