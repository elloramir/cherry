package b {
  import c.d.Z;

  public class Y {
    public function value():int {
      var z:Z = new Z();
      return z.value() + 25;
    }
  }
}
