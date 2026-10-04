package {
  public class A {
    public var v:Number;
    public function A(x:Number) { v = x; }
    public function value():Number { return v; }
  }
  public class B extends A {
    public function B(x:Number) { super(x); }
  }
  public class Main {
    public function Main() {
      var b:B = new B(42);
      trace(b.value());
    }
  }
}
