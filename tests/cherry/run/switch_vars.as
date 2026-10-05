package {
  public class Main {
    public function Main() {
      var k:int = 1;
      switch (k) {
        case 1:
          if (k > 0) { var a:int = 5; trace(a); } else { var b:int = 6; trace(b); }
          break;
        default:
          var z:int = 3;
          trace(z);
      }
      trace(a, z);
    }
  }
}
