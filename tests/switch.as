package {
  public class Main {
    public function Main() {
      var i:int = 0;
      for (i = 1; i <= 4; i += 1) {
        switch (i) {
          case 1: trace("one"); break;
          case 2:
          case 3: trace("two-or-three"); break;
          default: trace("other"); break;
        }
      }
    }
  }
}
