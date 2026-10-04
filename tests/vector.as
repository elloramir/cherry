package {
  public class Main {
    public function Main() {
      var v:Vector.<Number> = new Vector.<Number>();
      v.push(10);
      v.push(20);
      v.push(30);
      trace(v.length);
      trace(v[0] + v[1] + v[2]);
      v[1] = 5;
      trace(v[1]);
      trace(v.pop());
    }
  }
}
