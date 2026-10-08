package shapes {
  public class Box {
    internal function seal():void {}
  }
}

package {
  import shapes.Box;

  public class Main {
    public function Main() {
      var b:Box = null;
      b.seal();
    }
  }
}

// error: 'seal' is internal to the package of class 'Box'
