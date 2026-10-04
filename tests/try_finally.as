package {
  public function check(x:Number):Number {
    if (x < 0) { throw "negative"; }
    return x;
  }
  public class Main {
    public function Main() {
      try {
        var r:Number = check(-1);
        trace(r);
      } catch (e:*) {
        trace("caught: " + e);
      } finally {
        trace("finally");
      }
      trace("after");
    }
  }
}
