package {
  public class Node {
    public var name:String;
    public var next:Node;
    public function Node(name:String) { this.name = name; }
    public function label():String { return name + "!"; }
    public function me():Node { return this; }
    public function chain(n:String):Node { next = new Node(n); return next; }
  }

  public class Main {
    private var keep:Array = [];

    private function make(i:int):String { var s:String = "item" + i; return s + "/" + (i * 2); }

    private function pick(a:*, b:*):* { return a == null ? b : a; }

    public function Main() {
      var total:int = 0;
      var i:int = 0;
      while (i < 2000) {
        var n:Node = new Node("n" + i);
        total += n.me().me().label().length;
        total += make(i).length;
        total += String(pick(null, "x" + i)).length;
        n.chain("a" + i).chain("b" + i);
        keep.push(n.next.next.name);
        if (keep.length > 5) { keep.shift(); }
        total += new Node("t" + i).me().name.length;
        i += 1;
      }
      trace(total, keep.join(","));
      var words:Array = [];
      for (i = 0; i < 100; i++) { words.push("w" + (i % 7)); }
      var joined:String = "";
      for each (var w:String in words) { joined += w.toUpperCase() + ","; }
      trace(joined.length, joined.substr(0, 20));
      var o:Object = {};
      for (i = 0; i < 500; i++) { o["k" + (i % 20)] = "v" + i; }
      var cnt:int = 0;
      for (var k:String in o) { cnt += String(o[k]).length; }
      trace(cnt);
      var fs:Array = [];
      for (i = 0; i < 5; i++) { var j:int = i; fs.push(function():String { return "f" + j; }); }
      var out:String = "";
      for (i = 0; i < fs.length; i++) { out += fs[i](); }
      trace(out);
      try {
        for (i = 0; i < 100; i++) {
          if (i == 50) { throw new Error("boom" + i); }
          total += ("x" + i).length;
        }
      } catch (e:Error) {
        trace(e.message, total);
      }
    }
  }
}
