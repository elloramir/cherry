
package {
  public class Main {
    public function Main() {
      var h:Helper = new Helper();
      if (h.twice() != 2) { throw new Error("twice " + h.twice()); }
      var c:Counter = new Counter();
      c.inc();
      if (c.n != 1) { throw new Error("counter"); }
    }
  }
}
