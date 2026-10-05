package {
class A { public function get x():int { return 1; } public function get x():int { return 2; } }
  public class Main {

    public function Main() {

    }
  }
}

// error: duplicate definition of 'x' in class 'A'
