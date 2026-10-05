package {

  public class Main {
private function f(x:int):int { return x * 2; }
    public function Main() {
var g:Function = f; trace(g(4), [1,2].map(f).length);
    }
  }
}
