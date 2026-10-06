package {
  import a.A;
  import b.B;

  public class Main {
    public function Main() {
      if (new A().name() != "A") { throw new Error("A"); }
      if (new B().name() != "B") { throw new Error("B"); }
      if (new A().other() != "B") { throw new Error("A.other"); }
      if (new B().other() != "A") { throw new Error("B.other"); }
    }
  }
}
