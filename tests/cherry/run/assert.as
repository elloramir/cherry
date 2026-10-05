package {
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      Assert.eq("equal", 3, 3);
      Assert.eq("nan", NaN, NaN);
      Assert.eq("close numbers", 0.3, 0.1 + 0.2);
      Assert.isTrue("true", 1 < 2);
      Assert.isFalse("false", 2 < 1);
      Assert.isNull("null", null);
      Assert.throws("caught", "RangeError: bad", function():void { throw new RangeError("bad"); });
      Assert.throws("failures throw", "Error: assertion failed: nope", function():void { Assert.eq("nope", 1, 2); });
    }
  }
}
