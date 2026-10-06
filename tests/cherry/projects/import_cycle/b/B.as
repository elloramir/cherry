package b {
  import a.A;

  public class B {
    public function name():String { return "B"; }
    public function other():String { return new A().name(); }
  }
}
