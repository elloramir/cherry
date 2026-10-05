package {
  public class Child {
    public var parent:WeakRef;
    public var name:String;
    public function Child(parent:Parent, name:String) { this.parent = new WeakRef(parent); this.name = name; }
    public function owner():String { var p:Parent = Parent(parent.target); return p == null ? "gone" : p.name; }
  }

  public class Parent {
    public var name:String;
    public var kids:Array = [];
    public function Parent(name:String) { this.name = name; }
    public function add(n:String):Child { var c:Child = new Child(this, n); kids.push(c); return c; }
  }

  public class Main {
    private function top():int { return mem_load_i32(8); }

    private function cycle(rounds:int):void {
      for (var i:int = 0; i < rounds; i++) {
        var p:Parent = new Parent("p" + i);
        p.add("a");
        p.add("b");
      }
    }

    public function Main() {
      var p:Parent = new Parent("root");
      var kid:Child = p.add("x");
      var w:WeakRef = new WeakRef(p);
      trace(kid.owner(), w.target == p);
      p = null;
      trace(kid.owner(), w.target == null);

      var other:Parent = new Parent("keep");
      var w2:WeakRef = new WeakRef(other);
      var w3:WeakRef = new WeakRef(other);
      w3 = null;
      trace(w2.target.name);
      other = null;
      trace(w2.target);

      cycle(100);
      var before:int = top();
      cycle(10000);
      var growth:int = top() - before;
      if (growth >= 65536) { throw new Error("leak " + growth); }
      trace("bounded");
    }
  }
}
