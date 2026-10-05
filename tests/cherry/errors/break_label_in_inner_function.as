package {

  public class Main {

    public function Main() {
a: for (;;) { var f:Function = function():void { break a; }; }
    }
  }
}

// error: unknown label in break
