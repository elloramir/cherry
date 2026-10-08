package {
  public class Item {
    public var name:String;
    public var tags:Array;
    public function Item(name:String) { this.name = name; tags = ["a", name]; }
    public function label():String { return name + "#" + tags.length; }
  }

  public class Main {
    private function pick(a:*, b:*):* { return a == null ? b : a; }

    private function work(rounds:int):int {
      var total:int = 0;
      var o:Object = {};
      for (var i:int = 0; i < rounds; i++) {
        var it:Item = new Item("n" + i);
        total += it.label().length;
        total += String(pick(null, "x" + i)).length;
        o["k" + (i % 8)] = i;
        total += new Item("t" + i).label().length;
        var arr:Array = [i, "s" + i, [i]];
        total += arr.length;
        total += ("a" + i + "b").length;
      }
      return total;
    }

    private function top():int { return __memLoadI32(8); }

    public function Main() {
      work(200);
      var before:int = top();
      work(20000);
      var growth:int = top() - before;
      if (growth >= 65536) { throw new Error("leak " + growth); }
      trace("bounded");
    }
  }
}
