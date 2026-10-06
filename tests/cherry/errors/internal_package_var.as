package Q {
  public var shown:String = "p";
  var hidden:String = "x";
}

package {
  public class Main {
    public function Main() {
      trace(Q.shown);
      trace(Q.hidden);
    }
  }
}

// error: 'hidden' is internal to the package 'Q'
