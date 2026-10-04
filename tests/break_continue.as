package {
  public class Main {
    public function Main() {
      var i:int = 0;
      while (true) {
        if (i >= 3) { break; }
        i += 1;
      }
      trace(i);
      var j:int = 0;
      for (var k:int = 0; k < 5; k += 1) {
        if (k == 2) { continue; }
        j += k;
      }
      trace(j);
    }
  }
}
