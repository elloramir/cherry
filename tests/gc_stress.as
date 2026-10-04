package {
  public class Node {
    public var value:Number;
    public function Node(v:Number) { value = v; }
  }
  public class Main {
    public function Main() {
      var i:int = 0;
      var total:Number = 0;
      while (i < 200000) {
        var n:Node = new Node(i);
        total += n.value;
        i += 1;
      }
      trace(total);
    }
  }
}
