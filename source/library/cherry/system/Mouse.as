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
  /** The mouse over a window (`Window.mouse`). */
  public class Mouse {
    private var id:int;

    /** The mouse of the window with this handle; a program gets it from `Window.mouse`. */
    public function Mouse(window:int) {
      id = window;
    }

    /** Cursor x in window pixels. */
    public function get x():Number { return mouse_x(id); }
    /** Cursor y in window pixels. */
    public function get y():Number { return mouse_y(id); }
    /** True while the button (0 left, 1 right, 2 middle) is held. */
    public function isDown(button:int):Boolean { return mouse_down(id, button); }
    /** Wheel turned sideways since the previous frame (positive to the right). */
    public function get wheelX():Number { return wheel_x(id); }
    /** Wheel turned since the previous frame (positive away from the user, up). */
    public function get wheelY():Number { return wheel_y(id); }

    private static native function mouse_x(window:int):Number;
    private static native function mouse_y(window:int):Number;
    private static native function mouse_down(window:int, button:int):Boolean;
    private static native function wheel_x(window:int):Number;
    private static native function wheel_y(window:int):Number;
  }
}
