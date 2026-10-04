package {
  public class Main {
    public function Main() {
      trace("hello from AS3");
      var x:int = 0x10 + 3.14;
      var s:String = 'single';
      /* block comment */
      if (x >= 16 && s !== null) {
        trace(s.length);
      }
    }
  }
}
