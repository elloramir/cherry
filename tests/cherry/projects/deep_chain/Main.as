package {
  import a.X;

  public class Main {
    public function Main() {
      var x:X = new X();
      if (x.value() != 100) { throw new Error("chain value is " + x.value()); }
    }
  }
}
