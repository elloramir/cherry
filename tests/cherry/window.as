// Needs a display, so it is not part of test.sh: cherry run tests/cherry/window.as
// What the window, the keyboard and the mouse promise, checked from inside the program; it throws on the first thing that is not so.
package {
  import cherry.system.Keyboard;
  import cherry.system.Mouse;
  import cherry.system.Window;

  public class Main {
    private var frames:int;
    private var started:Number;

    public function Main() {
      Window.open("window test", 64, 64);
      Window.setInitEvent(init);
      Window.setFrameEvent(frame);
    }

    private function expect(label:String, want:*, got:*):void {
      if (want !== got) { throw new Error(label + ": wanted " + want + ", got " + got); }
    }

    private function init():void {
      Window.setTitle("window test, a title");
      expect("a window is not full screen", false, Window.isFullscreen);
      Window.setVsync(false);
      expect("vsync off", false, Window.vsync);
      Window.setVsync(true);
      expect("vsync on", true, Window.vsync);
      Window.setVsync(false);
      Window.clipboard = "olá, clipboard";
      expect("the clipboard keeps what was set", "olá, clipboard", Window.clipboard);
      Window.clipboard = "";
      expect("and an empty one", "", Window.clipboard);
      if (Window.dpiScale < 1) { throw new Error("the dpi scale is " + Window.dpiScale); }
      if (Window.time < 0 || Window.time > 5) { throw new Error("the time is " + Window.time); }
      Mouse.hide();
      expect("the cursor is hidden", true, Mouse.isHidden);
      Mouse.show();
      expect("and shown", false, Mouse.isHidden);
      Mouse.setCursor(Mouse.POINTING_HAND);
      Mouse.setCursor(Mouse.DEFAULT);
      expect("no mouse button is held", true, Mouse.isUp(0));
      expect("the mouse did not move", 0, Mouse.deltaX);
      expect("no key is held", true, Keyboard.isUp(Keyboard.A));
      expect("nothing was typed", 0, Keyboard.nextChar());
      expect("no files were dropped", 0, Window.droppedFiles.length);
      Window.setTargetFps(100);
    }

    // 30 frames held to 100 a second take a third of a second, and not much longer
    private function frame():void {
      frames += 1;
      if (frames == 1) { started = Window.time; }
      if (frames == 31) {
        var took:Number = Window.time - started;
        if (took < 0.28 || took > 0.45) { throw new Error("30 frames at 100 a second took " + took + " s"); }
        Window.close();
      }
    }
  }
}
