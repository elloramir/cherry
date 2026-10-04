package {
  public class Main {
    public function Main() {
      var v:Vector.<String> = new Vector.<String>();
      v.push("a");
      v.push("b");
      v.push("c");
      trace(v.length);
      trace(v[0]);
      trace(v[2]);
      var i:int = 0;
      var s:String = "";
      for each (var x:String in v) { s = s + x; }
      trace(s);
    }
  }
}
