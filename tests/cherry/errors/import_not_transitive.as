package A1 {
  public class Shown {}
}

package B1 {
  import A1.*;
}

package {
  import B1.*;

  public class Main {
    public function Main() {
      var s:* = new Shown();
    }
  }
}

// error: undefined type 'Shown'
