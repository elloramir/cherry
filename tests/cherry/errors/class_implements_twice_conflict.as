package {
interface I { function f():int; } interface J { function f():String; } class A implements I, J { public function f():int { return 1; } }
  public class Main {

    public function Main() {

    }
  }
}

// error: 'f' does not match the signature declared by interface 'J'
