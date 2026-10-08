package {
  import cherry.math.Rng;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var a:Rng = new Rng(42);
      var b:Rng = new Rng(42);
      var same:Boolean = true;
      for (var i:int = 0; i < 100; i++) {
        if (a.next() != b.next()) { same = false; }
      }
      Assert.isTrue("the same seed gives the same numbers", same);

      a.reset(7);
      b.reset(8);
      var differs:Boolean = false;
      for (var j:int = 0; j < 10; j++) {
        if (a.next() != b.next()) { differs = true; }
      }
      Assert.isTrue("another seed gives other numbers", differs);

      var zero:Rng = new Rng(0);
      Assert.isTrue("the seed 0 works", zero.next() != 0 || zero.next() != 0);

      var rng:Rng = new Rng(1);
      var counts:Array = [0, 0, 0, 0, 0];
      var inRange:Boolean = true;
      var fractions:Boolean = true;
      var signs:int = 0;
      for (var k:int = 0; k < 5000; k++) {
        var n:int = rng.integer(5);
        if (n < 0 || n > 4) { inRange = false; }
        counts[n] += 1;
        var f:Number = rng.fraction();
        if (f < 0 || f >= 1) { fractions = false; }
        var s:int = rng.sign();
        if (s != -1 && s != 1) { inRange = false; }
        signs += s;
        var between:int = rng.between(-3, 4);
        if (between < -3 || between > 3) { inRange = false; }
      }
      Assert.isTrue("integer, between and sign stay in their ranges", inRange);
      Assert.isTrue("fraction is from 0 up to 1", fractions);
      for (var c:int = 0; c < 5; c++) { Assert.isTrue("every value comes up, about as often (" + counts[c] + ")", counts[c] > 800 && counts[c] < 1200); }
      Assert.isTrue("both signs come up (" + signs + ")", Math.abs(signs) < 400);

      var always:Boolean = true;
      var never:Boolean = false;
      for (var m:int = 0; m < 100; m++) {
        if (!rng.chance(1)) { always = false; }
        if (rng.chance(0)) { never = true; }
      }
      Assert.isTrue("a probability of 1 always happens", always);
      Assert.isFalse("and of 0 never", never);
    }
  }
}
