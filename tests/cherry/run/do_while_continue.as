package {
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var n:int = 0;
      do {
        n++;
        if (n < 10) { continue; }
      } while (n < 3);
      Assert.eq("continue in do-while tests the condition", 3, n);

      var steps:int = 0;
      outer:
      do {
        steps++;
        var j:int = 0;
        do {
          j++;
          if (j == 2) { continue outer; }
        } while (j < 5);
      } while (steps < 4);
      Assert.eq("labeled continue reaches the condition of the outer loop", 4, steps);

      var big:Number = 1e21;
      Assert.eq("int of a huge number wraps modulo 2^32", -559939584, int(big));
      Assert.eq("int of infinity is 0", 0, int(1 / (big - big)));
    }
  }
}
