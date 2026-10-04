package {
  public class Main {
    public function Main() {
      var i:int = 0;
      while (i < 50000) {
        var o:Object = { a: i, b: "s" + i };
        i += 1;
      }
      trace("done");
    }
  }
}
