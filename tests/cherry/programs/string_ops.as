package {
  public class Main {
    public function Main() {
      var s:String = "Hello, World";
      trace(s.length, s.charAt(0), s.charCodeAt(1), s.indexOf("o"), s.lastIndexOf("o"), s.substring(1, 4), s.substr(-5), s.slice(-5, -1), s.toUpperCase(), s.toLowerCase());
      trace(s.split(", ").join("|"), s.replace("World", "AS3"), s.search(/W/), s.match(/o/g).length, s.concat("!", "?"));
      var n:Number = 255; trace(n.toString(16), n.toFixed(2), parseInt("ff", 16), parseFloat("1.5e2"), int(3.9), uint(7), Number("12"), String(5) + 1);
    }
  }
}
