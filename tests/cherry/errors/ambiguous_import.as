package a { public function info():String { return "a"; } }
package b { public function info():String { return "b"; } }

package {
  import a.*;
  import b.*;

  public class Main {
    public function Main() {
      trace(info());
    }
  }
}

// error: ambiguous reference to 'info'
