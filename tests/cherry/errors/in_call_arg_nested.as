package {

  public class Main {
private function f(a:int):void {} private function g():void { f(f("s")); }
    public function Main() {

    }
  }
}

// error: argument 1: expected 'int', got 'String'
