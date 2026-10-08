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
    public static function isDown(button:int):Boolean { return mouse_isDown(button); }
    /** True during the frame in which the button went down. */
    public static function isPressed(button:int):Boolean { return mouse_isPressed(button); }
    /** True during the frame in which the button was let go. */
    public static function isReleased(button:int):Boolean { return mouse_isReleased(button); }
    /** Cursor shapes for `cursor`. */
    public static const DEFAULT:int = 0;
    public static const ARROW:int = 1;
    public static const IBEAM:int = 2;
    public static const CROSSHAIR:int = 3;
    public static const POINTING_HAND:int = 4;
    public static const RESIZE_EW:int = 5;
    public static const RESIZE_NS:int = 6;
    public static const RESIZE_NWSE:int = 7;
    public static const RESIZE_NESW:int = 8;
    public static const RESIZE_ALL:int = 9;
    public static const NOT_ALLOWED:int = 10;

    private static var shape:int = DEFAULT;

    /** True while the button is not held. */
    public static function isUp(button:int):Boolean { return !mouse_isDown(button); }
    /** How far the cursor moved sideways since the previous frame, in window pixels. It keeps counting while the mouse is locked. */
    public static function get deltaX():Number { return mouse_deltaX(); }
    /** How far the cursor moved up or down since the previous frame. */
    public static function get deltaY():Number { return mouse_deltaY(); }

    /** Shows the cursor over the window. */
    public static function show():void { mouse_show(true); }
    /** Hides the cursor over the window. */
    public static function hide():void { mouse_show(false); }
    /** True while the cursor is hidden. */
    public static function get isHidden():Boolean { return mouse_isHidden(); }
    /** Holds the cursor in the window and hides it, for a mouse that only moves things (a camera): `deltaX` and `deltaY` still tell how much. */
    public static function lock():void { mouse_lock(true); }
    /** Lets the cursor go. */
    public static function unlock():void { mouse_lock(false); }
    /** True while the cursor is held in the window. */
    public static function get isLocked():Boolean { return mouse_isLocked(); }
    /** The shape of the cursor over the window: one of the constants above. */
    public static function get cursor():int { return shape; }
    public static function set cursor(value:int):void {
      shape = value;
      mouse_setCursor(value);
    }

    /** Wheel turned sideways since the previous frame (positive to the right). */
    public static function get wheelX():Number { return mouse_wheelX(); }
    /** Wheel turned since the previous frame (positive away from the user, up). */
    public static function get wheelY():Number { return mouse_wheelY(); }

    private static native function mouse_x():Number;
    private static native function mouse_y():Number;
    private static native function mouse_isDown(button:int):Boolean;
    private static native function mouse_isPressed(button:int):Boolean;
    private static native function mouse_isReleased(button:int):Boolean;
    private static native function mouse_deltaX():Number;
    private static native function mouse_deltaY():Number;
    private static native function mouse_show(on:Boolean):void;
    private static native function mouse_isHidden():Boolean;
    private static native function mouse_lock(on:Boolean):void;
    private static native function mouse_isLocked():Boolean;
    private static native function mouse_setCursor(shape:int):void;
    private static native function mouse_wheelX():Number;
    private static native function mouse_wheelY():Number;
  }
}
