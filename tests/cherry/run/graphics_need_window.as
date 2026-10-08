package {
  import cherry.graphics.OpenGL;
  import cherry.system.Window;

  public class Main {
    public function Main() {
      if (Window.isOpen) { throw new Error("a window that was never opened is open"); }
      OpenGL.clear(0);
    }
  }
}
