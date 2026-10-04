package {
  public class Count {
    public function Count():void {
      var i:int = 0;
      while (i < 3) { trace("tick"); i = i + 1; }
      if (i == 3) { trace("done"); }
    }
  }
}
