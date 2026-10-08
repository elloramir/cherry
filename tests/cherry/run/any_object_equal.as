package {
  import cherry.test.Assert;

  public class Thing {}

  public class Main {
    public function Main() {
      var a:Thing = new Thing();
      var b:Thing = new Thing();
      var list:Array = [a, b, "text", 3];
      var n:Array = [1, 2];
      var f:Function = function():void {};
      var any:* = list[0];

      Assert.isTrue("an untyped element equals its object", list[0] == a);
      Assert.isTrue("and the object equals the element", a == list[0]);
      Assert.isFalse("another object is not equal", list[1] == a);
      Assert.isTrue("!= tells them apart", list[1] != a);
      Assert.isFalse("!= is false for the same object", list[0] != a);
      Assert.isTrue("=== works too", list[0] === a);
      Assert.isFalse("!== is false for the same object", list[0] !== a);
      Assert.isTrue("an untyped variable holding the object", any == a);
      Assert.isFalse("a string is not the object", list[2] == a);
      Assert.isFalse("a number is not the object", list[3] == a);
      Assert.isTrue("an array against an untyped value", [n][0] == n);
      Assert.isFalse("and another array", [[1, 2]][0] == n);
      Assert.isTrue("a function against an untyped value", [f][0] == f);
    }
  }
}
