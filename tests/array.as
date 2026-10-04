package {
  public class Main {
    public function Main() {
      var a:Array = [1, "two", true];
      trace(a.length);
      trace(a[0]);
      trace(a[1]);
      trace(a[2]);
      a.push(9.5);
      trace(a[3]);
      a[0] = "changed";
      trace(a[0]);
    }
  }
}
