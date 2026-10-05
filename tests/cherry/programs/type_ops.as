package {
  public class Main {
    public function Main() {
      var x:* = 5; var s:* = "t"; var o:* = {}; var a:* = [];
      trace(typeof x, typeof s, typeof o, x is Number, x is int, s is String, a is Array, o is Object, a as Array, x as String, null is Object);
      trace(x == 5, x === 5, s == "t", x != s, x + 1, s + 1, -x, ~x, !s, x << 2, x >> 1, x >>> 1, x & 3, x | 8, x ^ 1);
    }
  }
}
