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
  /** Base class of a game: extend it, open a window in the constructor and override the callbacks. */
  public class Window {
    /** Opens the window. */
    public function open(title:String = "cherry", width:int = 960, height:int = 540):void {
      gc_retain_ref(this);
      __open(title, width, height);
    }

    private native function __open(title:String, width:int, height:int):void;
    private native function __ready():Boolean;
    /** True once the window exists, from `onInit` on; graphics objects need it. */
    public function get isOpen():Boolean { return __ready(); }
    /** Closes the window and ends the program. */
    public native function close():void;
    /** Client width in pixels. */
    public native function width():int;
    /** Client height in pixels. */
    public native function height():int;
    /** Seconds the last frame took; scale movement by it so speed does not depend on the refresh rate. */
    public native function deltaTime():Number;

    /** Called once after the window is created. */
    public function onInit():void {}
    /** Called every frame; draw here. */
    public function onFrame():void {}
    /** Called for input events. */
    public function onEvent():void {}
    /** Called when the window is closing. */
    public function onClose():void {}
  }
}
