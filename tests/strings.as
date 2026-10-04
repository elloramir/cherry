package {
  public class Refs {
    public function Refs():void {
      var a:String = "alpha";
      var b:String = "beta";
      if (a.length > 0) {
        var c:String = "gamma";
        trace(c);
      }
      trace(a);
      trace(b);
    }
  }
}
