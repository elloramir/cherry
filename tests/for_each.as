package {
  public class Main {
    public function Main() {
      var v:Vector = new Vector();
      v.push(1);
      v.push(2);
      v.push(3);
      var sum:Number = 0;
      for each (var n:Number in v) {
        sum += n;
      }
      trace(sum);
    }
  }
}
