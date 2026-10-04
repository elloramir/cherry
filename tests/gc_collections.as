package {
  public class Main {
    public function Main() {
      var i:int = 0;
      while (i < 100000) {
        var a:Array = [i, "item", i + 1];
        i += 1;
      }
      trace("done");
    }
  }
}
