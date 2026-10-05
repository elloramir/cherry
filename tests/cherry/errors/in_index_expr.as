package {

  public class Main {

    public function Main() {
var a:Array = []; a[(function():int { return "s"; })()] = 1;
    }
  }
}

// error: return type 'String' does not match 'int'
