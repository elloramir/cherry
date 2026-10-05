package {
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      Assert.eq("a different value", 1, 2);
      trace("unreachable");
    }
  }
}
