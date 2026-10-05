package {

  public class Main {

    public function Main() {
var o:Object = {a:1}; var s:String = delete o.a;
    }
  }
}

// error: cannot assign 'Boolean' to 'String'
