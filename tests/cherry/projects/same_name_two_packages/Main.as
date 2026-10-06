package {
  import one.First;
  import two.Second;
  import two.Maker;

  public class Main {
    public function Main() {
      var f:First = new First();
      if (f.test() != 1) { throw new Error("First"); }
      var s:Second = new Second();
      if (s.test() != 2) { throw new Error("Second"); }
      var m:Maker = new Maker();
      if (m.test() != 20) { throw new Error("Maker (uses two.Item)"); }
    }
  }
}
