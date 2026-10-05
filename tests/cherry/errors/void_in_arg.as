package {

  public class Main {
private function f():void {} private function g(a:int):void {}
    public function Main() {
g(f());
    }
  }
}

// error: argument 1: expected 'int', got 'void'
