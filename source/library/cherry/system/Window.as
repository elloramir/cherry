/*
** Copyright (c) 2026 Elloramir
**
** Permission is hereby granted, free of charge, to any person obtaining a copy
** of this software and associated documentation files (the "Software"), to
** deal in the Software without restriction, including without limitation the
** rights to use, copy, modify, merge, publish, distribute, sublicense, and/or
** sell copies of the Software, and to permit persons to whom the Software is
** furnished to do so, subject to the following conditions:
**
** The above copyright notice and this permission notice shall be included in
** all copies or substantial portions of the Software.
**
** THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
** IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
** FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
** AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
** LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
** FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS
** IN THE SOFTWARE.
*/


package cherry.system {
  import cherry.graphics.OpenGL;

  /**
   * The window of the program, and there is one: everything here is static. Open it in the constructor of the main class and give
   * it the methods to call, which the runtime calls once the window exists (a method keeps its object, no `bind` is needed).
   * What is drawn is up to `OpenGL` and `Batcher`, from the init event on.
   *
   * <pre>
   * public class Main {
   *   public function Main() {
   *     Window.open("hello", 640, 360);
   *     Window.setFrameEvent(frame);
   *   }
   *   private function frame():void {
   *     if (Keyboard.isPressed(Keyboard.ESCAPE)) { Window.close(); }
   *   }
   * }
   * </pre>
   */
  public class Window {
    private static var opened:Boolean;
    private static var init:Function;
    private static var frame:Function;
    private static var input:Function;
    private static var closing:Function;

    /** Opens the window, which shows once the constructor of the main class returns. Throws an Error when it is already open. */
    public static function open(title:String = "cherry", width:int = 960, height:int = 540):void {
      if (opened) { throw new Error("the window is already open"); }
      opened = true;
      window_open(title, width, height);
    }

    /** True once the window exists, from the init event on. */
    public static function get isOpen():Boolean { return opened && window_ready(); }

    /** Sets what is called once, after the window is created: the place to load what needs the graphics. */
    public static function setInitEvent(callback:Function):void { init = callback; }
    /** Sets what is called every frame; draw there. */
    public static function setFrameEvent(callback:Function):void { frame = callback; }
    /** Sets what is called for each input event, after the keyboard and the mouse took it in. */
    public static function setInputEvent(callback:Function):void { input = callback; }
    /** Sets what is called when the window is closing. */
    public static function setCloseEvent(callback:Function):void { closing = callback; }

    /** Closes the window and ends the program. */
    public static function close():void { window_close(); }
    /** Client width in pixels. */
    public static function width():int { return window_width(); }
    /** Client height in pixels. */
    public static function height():int { return window_height(); }
    /** Seconds between the start of the last frame and the start of this one, as measured (not smoothed); scale movement by it so speed does not depend on the refresh rate. */
    public static function deltaTime():Number { return window_delta(); }

    /** Milliseconds the previous frame's event took, with the drawing it started: the part of the frame that is the program's. */
    public static function get frameMs():Number { return window_stat(0); }
    /** Milliseconds between the previous frame's end and its next start: showing the frame, waiting for the display, handling events. */
    public static function get idleMs():Number { return window_stat(1); }
    /** Input events handled between the two previous frames. */
    public static function get eventCount():int { return window_stat(2); }
    /** Frames shown so far. */
    public static function get frameCount():int { return window_stat(3); }

    /** Who made the graphics driver. Needs the graphics: from the init event on. */
    public static function get driverVendor():String { return driverText(OpenGL.VENDOR); }
    /** The graphics driver and the hardware it drives (a name with "llvmpipe" or "software" in it is no graphics card). */
    public static function get driverName():String { return driverText(OpenGL.RENDERER); }
    /** The version of OpenGL ES the driver gives. */
    public static function get driverVersion():String { return driverText(OpenGL.VERSION); }
    /** The version of the shading language. */
    public static function get shadingLanguage():String { return driverText(OpenGL.SHADING_LANGUAGE_VERSION); }

    private static function driverText(which:int):String {
      var buffer:int = mem_alloc(256);
      var length:int = OpenGL.getString(which, buffer, 256);
      var s:String = length > 0 ? strCopy(buffer, length) : "";
      mem_free(buffer);
      return s;
    }

    // every frame begins drawing into the window, all of it, with no scissor
    private static function toWindow():void {
      OpenGL.bindFramebuffer(OpenGL.FRAMEBUFFER, 0);
      OpenGL.viewport(0, 0, window_width(), window_height());
      OpenGL.disable(OpenGL.SCISSOR_TEST);
    }

    // what the runtime calls: the names are the ones of the target in the compiler
    // each copies the function first: a handler that sets another one in its place would free the closure it is running
    internal static function dispatchInit():void {
      var f:Function = init;
      toWindow();
      if (f != null) { f(); }
    }
    internal static function dispatchFrame():void {
      var f:Function = frame;
      toWindow();
      if (f != null) { f(); }
    }
    internal static function dispatchEvent():void {
      var f:Function = input;
      if (f != null) { f(); }
    }
    internal static function dispatchClose():void {
      var f:Function = closing;
      if (f != null) { f(); }
    }

    private static native function window_open(title:String, width:int, height:int):void;
    private static native function window_ready():Boolean;
    private static native function window_stat(which:int):Number;
    private static native function window_close():void;
    private static native function window_width():int;
    private static native function window_height():int;
    private static native function window_delta():Number;
  }
}
