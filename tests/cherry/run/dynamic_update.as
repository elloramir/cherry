package {
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var cnt:Object = {};
      var words:Array = ["a", "b", "a", "c", "a", "b"];
      for (var i:int = 0; i < words.length; i++) {
        var w:String = words[i];
        if (cnt[w] == null) { cnt[w] = 0; }
        cnt[w]++;
      }
      Assert.eq("counting words", "3,2,1", cnt["a"] + "," + cnt["b"] + "," + cnt["c"]);

      cnt["a"] += 10;
      cnt["b"] -= 1;
      cnt["c"] *= 7;
      Assert.eq("compound assignment on an index", "13,1,7", cnt["a"] + "," + cnt["b"] + "," + cnt["c"]);

      var s:Object = {t: "x"};
      s["t"] += "yz";
      Assert.eq("text appended to an index", "xyz", s["t"]);

      var u:* = {n: 5};
      var k:String = "n";
      var before:Number = u[k]++;
      Assert.eq("postfix gives the old value", 5, before);
      Assert.eq("and the new one is kept", 6, u[k]);
      Assert.eq("prefix gives the new value", 7, ++u[k]);
      Assert.eq("postfix decrement gives the old value", 7, u[k]--);
      Assert.eq("and the new one is kept again", 6, u[k]);

      var p:* = {n: 5};
      var old:Number = p.n++;
      Assert.eq("the same on a property: old value", 5, old);
      Assert.eq("new value", 6, p.n);
      Assert.eq("prefix on a property", 7, ++p.n);

      var arr:* = [1, 2, 3];
      arr[1] += 40;
      Assert.eq("an array held as untyped", "1,42,3", arr.join(","));
    }
  }
}
