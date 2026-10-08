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
    private static var titleText:String = "cherry";
    private static var targetRate:int;
    private static var resized:Function;
    private static var focus:Function;
    private static var closeRequest:Function;
    private static var dropped:Function;

    /** Opens the window, which shows once the constructor of the main class returns. Throws an Error when it is already open. */
    public static function open(title:String = "cherry", width:int = 960, height:int = 540):void {
      if (opened) { throw new Error("the window is already open"); }
      opened = true;
      titleText = title;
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
    /** Sets what is called when the size of the window changed: `width` and `height` have the new one. */
    public static function setResizeEvent(callback:Function):void { resized = callback; }
    /** Sets what is called when the window gains or loses the focus, or is minimized or restored (`isFocused`, `isMinimized`). */
    public static function setFocusEvent(callback:Function):void { focus = callback; }
    /** Sets what is called when something asks the window to close (its button, `close`). It can call `cancelClose` to keep it open, to ask about unsaved work. */
    public static function setCloseRequestEvent(callback:Function):void { closeRequest = callback; }
    /** Sets what is called when files were dropped on the window: `droppedFiles` has their paths. */
    public static function setDropEvent(callback:Function):void { dropped = callback; }

    /** Keeps the window open when it was asked to close; only in the close request event. */
    public static function cancelClose():void { window_cancelClose(); }

    /** The title of the window. */
    public static function get title():String { return titleText; }
    public static function set title(text:String):void {
      titleText = text;
      if (window_ready()) { window_setTitle(text); }
    }
    /** True while the window fills the screen. */
    public static function get isFullscreen():Boolean { return window_isFullscreen(); }
    /** Goes to full screen, or back to a window. */
    public static function toggleFullscreen():void { window_toggleFullscreen(); }
    /** True while the window has the focus of the keyboard. */
    public static function get isFocused():Boolean { return window_isFocused(); }
    /** True while the window is minimized. */
    public static function get isMinimized():Boolean { return window_isMinimized(); }
    /** How many pixels of the window a point of the screen has: 1 on an ordinary display, 2 on a high density one. */
    public static function get dpiScale():Number { return window_dpiScale(); }

    /** Seconds since the window was created. */
    public static function get time():Number { return window_time(); }
    /** Frames shown each second, averaged over the last half second. */
    public static function get fps():Number { return window_fps(); }
    /** True while frames wait for the display (the default); false shows each one as soon as it is drawn. Without it a program runs as fast as it can: `targetFps` holds it. */
    public static function get vsync():Boolean { return window_isVsync(); }
    public static function set vsync(on:Boolean):void { window_setVsync(on); }
    /** Holds the program to this many frames a second by waiting at the end of each; 0 lets it go. It matters without vsync. */
    public static function get targetFps():int { return targetRate; }
    public static function set targetFps(fps:int):void {
      targetRate = fps > 0 ? fps : 0;
      window_setTargetFps(targetRate);
    }

    /** The text of the clipboard of the system. */
    public static function get clipboard():String {
      var length:int = window_getClipboard(0, 0);
      if (length == 0) { return ""; }
      var buffer:int = memAlloc(length + 1);
      window_getClipboard(buffer, length + 1);
      var text:String = strCopy(buffer, length);
      memFree(buffer);
      return text;
    }
    public static function set clipboard(text:String):void { window_setClipboard(text); }

    /** The paths of the files dropped on the window, in the drop event. */
    public static function get droppedFiles():Array {
      var paths:Array = [];
      var count:int = window_droppedCount();
      for (var i:int = 0; i < count; i++) {
        var length:int = window_droppedPath(i, 0, 0);
        var buffer:int = memAlloc(length + 1);
        window_droppedPath(i, buffer, length + 1);
        paths.push(strCopy(buffer, length));
        memFree(buffer);
      }
      return paths;
    }

    /** Closes the window and ends the program. */
    public static function close():void { window_close(); }
    /** Client width in pixels. */
    public static function get width():int { return window_width(); }
    /** Client height in pixels. */
    public static function get height():int { return window_height(); }
    /** Seconds between the start of the last frame and the start of this one, as measured (not smoothed); scale movement by it so speed does not depend on the refresh rate. */
    public static function get deltaTime():Number { return window_deltaTime(); }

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
      var buffer:int = memAlloc(256);
      var length:int = OpenGL.getString(which, buffer, 256);
      var s:String = length > 0 ? strCopy(buffer, length) : "";
      memFree(buffer);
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
      window_setTitle(titleText);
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
    internal static function dispatchResize():void {
      var f:Function = resized;
      if (f != null) { f(); }
    }
    internal static function dispatchFocus():void {
      var f:Function = focus;
      if (f != null) { f(); }
    }
    internal static function dispatchCloseRequest():void {
      var f:Function = closeRequest;
      if (f != null) { f(); }
    }
    internal static function dispatchDrop():void {
      var f:Function = dropped;
      if (f != null) { f(); }
    }

    private static native function window_open(title:String, width:int, height:int):void;
    private static native function window_ready():Boolean;
    private static native function window_stat(which:int):Number;
    private static native function window_close():void;
    private static native function window_width():int;
    private static native function window_height():int;
    private static native function window_deltaTime():Number;
    private static native function window_setTitle(text:String):void;
    private static native function window_isFullscreen():Boolean;
    private static native function window_toggleFullscreen():void;
    private static native function window_isFocused():Boolean;
    private static native function window_isMinimized():Boolean;
    private static native function window_dpiScale():Number;
    private static native function window_time():Number;
    private static native function window_fps():Number;
    private static native function window_getClipboard(buffer:int, size:int):int;
    private static native function window_setClipboard(text:String):void;
    private static native function window_setVsync(on:Boolean):void;
    private static native function window_isVsync():Boolean;
    private static native function window_setTargetFps(fps:int):void;
    private static native function window_cancelClose():void;
    private static native function window_droppedCount():int;
    private static native function window_droppedPath(index:int, buffer:int, size:int):int;
  }
}
