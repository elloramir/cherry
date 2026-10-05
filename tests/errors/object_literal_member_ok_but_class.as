package {

  public class Main {

    public function Main() {
var o:Object = {}; o.x(); var s:String = o.y.z.w; var n:int = o.q; new Object().toString.nope;
    }
  }
}

// error: unknown member 'nope'
