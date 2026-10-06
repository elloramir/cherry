package {
  import my_pkg.Big_Name2;

  public class Main {
    public function Main() {
      var obj:Big_Name2 = new Big_Name2();
      if (obj.test() != 99) { throw new Error("Big_Name2"); }
    }
  }
}
