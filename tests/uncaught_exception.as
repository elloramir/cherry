package {
  public function explode():void {
    try {
      throw "fatal";
    } finally {
      trace("finally:uncaught");
    }
  }

  public class Main {
    public function Main() {
      explode();
      trace("unreachable");
    }
  }
}
