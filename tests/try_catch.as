package {
  public class Main {
    public function Main() {
      try {
        throw "boom";
      } catch (e:*) {
        trace("caught: " + e);
      }
      trace("after");
    }
  }
}
