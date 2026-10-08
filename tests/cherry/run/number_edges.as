package {
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var big:Number = 1e21;
      var tiny:Number = 1e-300;
      var zero:Number = 0;
      var inf:Number = 1 / zero;
      Assert.eq("modulo of a huge number", 6, big % 7);
      Assert.eq("modulo keeps the sign of the dividend", -1.5, -5.5 % 2);
      Assert.eq("modulo with a negative divisor", 1.5, 5.5 % -2);
      Assert.eq("modulo by zero is NaN", "NaN", String(5 % zero));
      Assert.eq("modulo of infinity is NaN", "NaN", String(inf % 3));
      Assert.eq("modulo by infinity is the dividend", 7, 7 % inf);
      Assert.eq("modulo of decimals is exact", "0.09999999999999998", String(0.3 % 0.1));
      Assert.eq("modulo of the extremes", "4.891554850853602e-301", String(1e300 % tiny));

      Assert.eq("int of 2^63", 0, int(9223372036854775808.0));
      Assert.eq("int above 2^63", -559939584, int(big));
      Assert.eq("int of a huge negative", 559939584, int(-big));
      Assert.eq("int of infinity", 0, int(inf));
      Assert.eq("int of NaN", 0, int(zero / zero));
      Assert.eq("uint of a huge negative", 559939584, uint(-big));
      Assert.eq("or on a huge number", -559939584, int(big) | 0);

      Assert.eq("tiny digits", "5e-324", String(5e-324));
      Assert.eq("denormal", "3e-320", String(3e-320));
      Assert.eq("smallest positional", "0.000001", String(0.000001));
      Assert.eq("first exponent", "1e-7", String(0.0000001));
      Assert.eq("last positional", "123456789012345680000", String(123456789012345680000.0));
      Assert.eq("first large exponent", "1e+21", String(big));
      Assert.eq("negative", "-0.00005315225960682587", String(-0.00005315225960682587));
      Assert.eq("largest", "1.7976931348623157e+308", String(1.7976931348623157e308));
    }
  }
}
