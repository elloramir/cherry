package {
  public class A { protected var v:int = 1; public function A(x:int = 0) { v += x; } public function who():String { return "A" + v; } protected function hook():void {} }
  public class B extends A { public function B() { super(5); } override public function who():String { return "B" + super.who(); } override protected function hook():void { v++; } }
  public class C extends B { override public function who():String { hook(); return "C" + super.who(); } }
  public class Main { public function Main() { var c:A = new C(); trace(c.who(), c is B, c as C, (c as B) != null, C(c).who()); } }
}
