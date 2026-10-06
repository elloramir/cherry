package a {
  import b.Y;

  public class X {
    public function value():int {
      var y:Y = new Y();
      return y.value() + 10;
    }
  }
}
