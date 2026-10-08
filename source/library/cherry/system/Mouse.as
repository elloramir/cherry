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
  /** The mouse over the window. Nothing to construct, it is all static. */
  public class Mouse {
    /** Cursor x in window pixels. */
    public static function get x():Number { return mouse_x(); }
    /** Cursor y in window pixels. */
    public static function get y():Number { return mouse_y(); }
    /** True while the button (0 left, 1 right, 2 middle) is held. */
    public static function isDown(button:int):Boolean { return mouse_down(button); }
    /** True during the frame in which the button went down. */
    public static function isPressed(button:int):Boolean { return mouse_pressed(button); }
    /** True during the frame in which the button was let go. */
    public static function isReleased(button:int):Boolean { return mouse_released(button); }
    /** Wheel turned sideways since the previous frame (positive to the right). */
    public static function get wheelX():Number { return wheel_x(); }
    /** Wheel turned since the previous frame (positive away from the user, up). */
    public static function get wheelY():Number { return wheel_y(); }

    private static native function mouse_x():Number;
    private static native function mouse_y():Number;
    private static native function mouse_down(button:int):Boolean;
    private static native function mouse_pressed(button:int):Boolean;
    private static native function mouse_released(button:int):Boolean;
    private static native function wheel_x():Number;
    private static native function wheel_y():Number;
  }
}
