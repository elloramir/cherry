package {
  import pkg.Front;
  public class Main {
    public function Main() {
      var f:Front = new Front();
      if (f.total() != 42) { throw new Error("wrong total " + f.total()); }
    }
  }
}
