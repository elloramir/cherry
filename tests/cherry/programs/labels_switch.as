package {
  public class Main {
    public function Main() {
      outer: for (var i:int = 0; i < 3; i++) { for (var j:int = 0; j < 3; j++) { if (j == 2) { continue outer; } if (i == 2) { break outer; } trace(i, j); } }
      var s:String = "b"; switch (s) { case "a": trace(1); break; case "b": case "c": trace(2); break; default: trace(3); }
      var k:int = 0; do { k++; } while (k < 3); while (k > 0) { k--; if (k == 1) { break; } }
    }
  }
}
