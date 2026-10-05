package shapes {
  public class Item {
    public function name():String { return "shapes.Item"; }
  }
}
package tools {
  public class Item {
    public function name():String { return "tools.Item"; }
  }
  public function tag():String { return "tools"; }
}
package {
  import shapes.Item;
  import cherry.geom.*;
  import cherry.collections.List;

  public class Main {
    public static function main():void {
      var a:Item = new Item();
      var b:tools.Item = new tools.Item();
      trace(a.name() + " " + b.name());
      var v:Vec2 = new Vec2(3, 4);
      trace(v.length());
      var q:cherry.geom.Rect = new cherry.geom.Rect(0, 0, 10, 5);
      trace(q.contains(2, 2));
      var list:List.<Vec2> = new List.<Vec2>();
      list.add(v);
      trace(list.size() + " " + list.get(0).x);
      var d:cherry.collections.Dictionary = new cherry.collections.Dictionary();
      d.set("k", 1);
      trace(d.get("k"));
      trace(Math.max(1, 2), JSON.stringify([1]), new Date(0).getUTCFullYear());
    }
  }
}
