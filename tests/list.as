package {
  public class Main {
    public function Main() {
      var l:List.<Number> = new List.<Number>();
      l.add(10);
      l.add(20);
      l.add(30);
      trace(l.size());
      trace(l.get(1));
      l.set(1, 99);
      trace(l.get(1));
      trace(l.indexOf(30));
      l.removeAt(0);
      trace(l.get(0));
      trace(l.size());
      var s:List.<String> = new List.<String>();
      s.add("a");
      s.add("b");
      trace(s.get(1));
    }
  }
}
