package {
  public dynamic class Bag { public var fixed:int = 1; }
  public class Main {
    public function Main() {
      var b:Bag = new Bag(); b.extra = 5; b["more"] = "s"; trace(b.fixed, b.extra, b.more, b.nothing);
      var o:Object = {a: 1, b: {c: [1, 2, 3]}}; trace(o.b.c.length, o["a"], "a" in o, delete o.a);
      for (var k:String in o) { trace(k); }
      for each (var v:* in [1, 2]) { trace(v); }
    }
  }
}
