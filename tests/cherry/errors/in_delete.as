package {

  public class Main {

    public function Main() {
var o:Object = {}; delete o[(function():int { return "s"; })()];
    }
  }
}

// error: return type 'String' does not match 'int'
