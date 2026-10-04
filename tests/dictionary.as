package {
  public class Main {
    public function Main() {
      var d:Dictionary = new Dictionary();
      d["a"] = 1;
      d["b"] = "two";
      trace(d["a"]);
      trace(d["b"]);
      trace(d.count);
      trace(d.has("a"));
      d.remove("a");
      trace(d.count);
      trace(d.has("a"));
      trace(d["z"]);
      d.set("x", 5);
      trace(d.get("x"));
    }
  }
}
