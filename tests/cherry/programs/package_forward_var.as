package a {
  public function f():int { return counter + 1; }
  public var counter:int = 5;
}
package { import a.f; public class Main { public function Main() { if (f() != 6) { throw new Error("forward var"); } } } }
