package {
  public class Main {
    public function Main() {
      var used:Used = new Used();
      if (used.value() != 42) { throw new Error("Used not working"); }

      var comment:String = "OnlyInComment";
      var str:String = "OnlyInString";
      if (comment != "OnlyInComment") { throw new Error("comment"); }
      if (str != "OnlyInString") { throw new Error("string"); }
    }
  }
}
