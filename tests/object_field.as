package {
  public class Node {
    public var next:Node;
    public var value:Number;
    public function Node(v:Number) { value = v; }
    public function describe():String { return "node " + value; }
  }
  public class Main {
    public function Main() {
      var a:Node = new Node(1);
      var b:Node = new Node(2);
      a.next = b;
      trace(a.next.describe());
      a.next = new Node(9);
      trace(a.next.describe());
    }
  }
}
