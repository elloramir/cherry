package {
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var numbers:Vector.<Number> = new Vector.<Number>();
      numbers.push(7);
      numbers.length = 5;
      Assert.eq("setting a longer length keeps what was there", 7, numbers[0]);
      Assert.eq("and fills the rest with zeros", 0, numbers[4]);
      Assert.eq("the length is what was set", 5, numbers.length);
      numbers.length = 1;
      Assert.eq("a shorter length cuts", 1, numbers.length);
      numbers.length = 3;
      Assert.eq("and what comes back is zero", 0, numbers[2]);

      var ints:Vector.<int> = new Vector.<int>(2);
      ints.length = 4;
      Assert.eq("the same for ints", 0, ints[3]);

      var strings:Vector.<String> = new Vector.<String>();
      strings.length = 2;
      Assert.eq("and strings are null", null, strings[1]);

      var cut:Vector.<int> = new Vector.<int>(3);
      Assert.throws("a negative length", "RangeError: invalid vector length -1", function():void { cut.length = -1; });
      Assert.eq("and the vector is as it was", 3, cut.length);

      var fixed:Vector.<int> = new Vector.<int>(2, true);
      Assert.throws("a fixed vector keeps its length", "RangeError: the vector is fixed-length", function():void { fixed.length = 3; });
    }
  }
}
