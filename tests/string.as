package {
  public class Main {
    public function Main() {
      var s:String = "Hello World";
      trace(s.charAt(0));
      trace(s.indexOf("World"));
      trace(s.substr(0, 5));
      trace(s.substring(6, 11));
      trace(s.toUpperCase());
      trace(s.toLowerCase());
      trace(parseInt("42") + 1);
      trace(parseFloat("2.5") * 2);
      trace(Number("7") + 1);
      trace(int("3") + 1);
    }
  }
}
