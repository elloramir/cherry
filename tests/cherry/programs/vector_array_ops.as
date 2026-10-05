package {
  public class Main {
    public function Main() {
      var a:Array = [3, 1, 2]; a.sort(); a.reverse(); a.push(4); a.unshift(0); a.splice(1, 1); a.concat([9]); trace(a.join(), a.indexOf(4), a.slice(1, 3), a.pop(), a.shift());
      var m:Array = a.map(function(x:*, i:int, arr:Array):* { return x * 2; }); var f:Array = a.filter(function(x:*, i:int, arr:Array):Boolean { return x > 1; });
      a.sortOn("length"); a.some(function(x:*, i:int, r:Array):Boolean { return true; }); a.every(function(x:*, i:int, r:Array):Boolean { return true; });
      var v:Vector.<Number> = new Vector.<Number>(3, true); v[0] = 1.5; v.fixed = false; v.push(2); trace(v.length, v.join("-"), v.indexOf(2));
    }
  }
}
