package {
  public class Broken {
    public function Broken():void {
      trace(missingVar);
      var n:int = "not a number";
      var f:Number = true;
    }
    public function bad():int {
      return "nope";
    }
  }
}
