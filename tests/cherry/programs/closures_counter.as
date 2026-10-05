package {
  public class Main {
    private function makeCounter():Function { var n:int = 0; return function():int { return ++n; }; }
    public function Main() { var c:Function = makeCounter(); c(); trace(c()); var fs:Array = []; for (var i:int = 0; i < 3; i++) { fs.push((function(k:int):Function { return function():int { return k * 2; }; })(i)); } trace(fs[2]()); }
  }
}
