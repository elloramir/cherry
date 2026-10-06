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
  /**
   * Base class of a game: extend it, open a window in the constructor and override the callbacks. A window is a handle the runtime gives
   * it; the `keyboard` and the `mouse` belong to that window, and so does the `GPU` that is made from it. A runtime that cannot open
   * another window makes `open` throw.
   */
  public class Window {
    private var id:int = -1;
    private var keys:Keyboard;
    private var pointer:Mouse;

    /** Opens the window. Throws an Error when the runtime has no room for another one. */
    public function open(title:String = "cherry", width:int = 960, height:int = 540):void {
      if (id >= 0) { throw new Error("the window is already open"); }
      var handle:int = window_open(title, width, height);
      if (handle < 0) { throw new Error("this runtime cannot open another window"); }
      gc_retain_ref(this);
      id = handle;
      keys = new Keyboard(handle);
      pointer = new Mouse(handle);
    }

    /** The number the runtime gave the window, for what is made from it; -1 until it is open. */
    public function get handle():int { return id; }
    /** True once the window exists, from `onInit` on; graphics objects need it. */
    public function get isOpen():Boolean { return id >= 0 && window_ready(id); }
    /** The keyboard of the window. */
    public function get keyboard():Keyboard { return keys; }
    /** The mouse over the window. */
    public function get mouse():Mouse { return pointer; }

    /** Closes the window and ends the program. */
    public function close():void { window_close(opened()); }
    /** Client width in pixels. */
    public function width():int { return window_width(opened()); }
    /** Client height in pixels. */
    public function height():int { return window_height(opened()); }
    /** Seconds the last frame took; scale movement by it so speed does not depend on the refresh rate. */
    public function deltaTime():Number { return window_delta(opened()); }

    /** Called once after the window is created. */
    public function onInit():void {}
    /** Called every frame; draw here. */
    public function onFrame():void {}
    /** Called for input events. */
    public function onEvent():void {}
    /** Called when the window is closing. */
    public function onClose():void {}

    private function opened():int {
      if (id < 0) { throw new Error("the window is not open yet"); }
      return id;
    }

    private native function window_open(title:String, width:int, height:int):int;
    private static native function window_ready(window:int):Boolean;
    private static native function window_close(window:int):void;
    private static native function window_width(window:int):int;
    private static native function window_height(window:int):int;
    private static native function window_delta(window:int):Number;
  }
}
