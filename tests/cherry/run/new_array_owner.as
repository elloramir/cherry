package {
  import cherry.test.Assert;

  public class Holder {
    public var items:Array = new Array(1, 2, 3);
    public var sized:Array = new Array(4);
    public function make():Array { return new Array(7, 8, 9); }
    public function sizedMake():Array { return new Array(5); }
    public function keep(a:Array):void { items = a; }
  }

  public class Main {
    private var field:Array;

    private function churn():void {
      var junk:Array = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];
      var more:Array = ["a", "b", "c", "d", "e", "f", "g", "h"];
      junk[0] = more.length;
    }

    private function returned():Array { return new Array(10, 20, 30); }

    public function Main() {
      var h:Holder = new Holder();
      churn();
      Assert.eq("an initializer keeps the array", "1,2,3", h.items.toString());
      Assert.eq("and a sized one", 4, h.sized.length);

      var a:Array = h.make();
      churn();
      Assert.eq("a function returns a new array", "7,8,9", a.toString());
      var b:Array = h.sizedMake();
      churn();
      Assert.eq("and a sized one", 5, b.length);

      var c:Array = new Array(1, 2);
      churn();
      Assert.eq("a variable keeps it", "1,2", c.toString());

      field = new Array(3, 4, 5);
      churn();
      Assert.eq("a field keeps it", "3,4,5", field.toString());

      h.keep(new Array(6, 7));
      churn();
      Assert.eq("an argument handed over", "6,7", h.items.toString());

      Assert.eq("returned from this class", "10,20,30", returned().toString());
      Assert.eq("used at once", 3, new Array(1, 2, 3).length);
    }
  }
}
