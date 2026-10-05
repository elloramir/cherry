package {
interface I { function f():int; } interface J { function f():String; } interface K extends I, J {}
  public class Main {

    public function Main() {

    }
  }
}

// error: interface 'K' inherits 'f' with two different signatures
