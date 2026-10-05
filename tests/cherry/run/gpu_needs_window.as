package {
  import cherry.graphics.gpu.GPU;
  import cherry.graphics.Renderer2D;
  import cherry.system.Window;

  public class Closed extends Window {}

  public class Main {
    public function Main() {
      var w:Closed = new Closed();
      if (w.isOpen) { throw new Error("a window that was never opened is open"); }
      var failed:Boolean = false;
      try {
        new Renderer2D(new GPU(w));
      } catch (e:Error) {
        failed = true;
        trace(e.message);
      }
      if (!failed) { throw new Error("a GPU was created without an open window"); }
    }
  }
}
