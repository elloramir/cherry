package Q {
  internal class Hidden {}
  public class Shown {}
}

package {
  import Q.*;

  public class Main {
    public function Main() {
      var h:* = new Hidden();
    }
  }
}

// error: undefined type 'Hidden'
