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
  /** The keyboard of the window: its state, and the key codes (same values as AS3). Nothing to construct, it is all static. */
  public class Keyboard {
    public static const BACKSPACE:int = 8;
    public static const TAB:int = 9;
    public static const ENTER:int = 13;
    public static const SHIFT:int = 16;
    public static const CONTROL:int = 17;
    public static const ALT:int = 18;
    public static const PAUSE:int = 19;
    public static const CAPS_LOCK:int = 20;
    public static const ESCAPE:int = 27;
    public static const SPACE:int = 32;
    public static const PAGE_UP:int = 33;
    public static const PAGE_DOWN:int = 34;
    public static const END:int = 35;
    public static const HOME:int = 36;
    public static const LEFT:int = 37;
    public static const UP:int = 38;
    public static const RIGHT:int = 39;
    public static const DOWN:int = 40;
    public static const INSERT:int = 45;
    public static const DELETE_KEY:int = 46;
    public static const NUM_0:int = 48;
    public static const NUM_1:int = 49;
    public static const NUM_2:int = 50;
    public static const NUM_3:int = 51;
    public static const NUM_4:int = 52;
    public static const NUM_5:int = 53;
    public static const NUM_6:int = 54;
    public static const NUM_7:int = 55;
    public static const NUM_8:int = 56;
    public static const NUM_9:int = 57;
    public static const A:int = 65;
    public static const B:int = 66;
    public static const C:int = 67;
    public static const D:int = 68;
    public static const E:int = 69;
    public static const F:int = 70;
    public static const G:int = 71;
    public static const H:int = 72;
    public static const I:int = 73;
    public static const J:int = 74;
    public static const K:int = 75;
    public static const L:int = 76;
    public static const M:int = 77;
    public static const N:int = 78;
    public static const O:int = 79;
    public static const P:int = 80;
    public static const Q:int = 81;
    public static const R:int = 82;
    public static const S:int = 83;
    public static const T:int = 84;
    public static const U:int = 85;
    public static const V:int = 86;
    public static const W:int = 87;
    public static const X:int = 88;
    public static const Y:int = 89;
    public static const Z:int = 90;
    public static const LEFT_WINDOW:int = 91;
    public static const RIGHT_WINDOW:int = 92;
    public static const NUM_0_PAD:int = 96;
    public static const NUM_1_PAD:int = 97;
    public static const NUM_2_PAD:int = 98;
    public static const NUM_3_PAD:int = 99;
    public static const NUM_4_PAD:int = 100;
    public static const NUM_5_PAD:int = 101;
    public static const NUM_6_PAD:int = 102;
    public static const NUM_7_PAD:int = 103;
    public static const NUM_8_PAD:int = 104;
    public static const NUM_9_PAD:int = 105;
    public static const MULTIPLY:int = 106;
    public static const PLUS:int = 107;
    public static const MINUS:int = 109;
    public static const DECIMAL:int = 110;
    public static const DIVIDE:int = 111;
    public static const F1:int = 112;
    public static const F2:int = 113;
    public static const F3:int = 114;
    public static const F4:int = 115;
    public static const F5:int = 116;
    public static const F6:int = 117;
    public static const F7:int = 118;
    public static const F8:int = 119;
    public static const F9:int = 120;
    public static const F10:int = 121;
    public static const F11:int = 122;
    public static const F12:int = 123;
    public static const NUM_LOCK:int = 144;
    public static const SCROLL_LOCK:int = 145;

    /** True while the key with this code is held. */
    public static function isDown(code:int):Boolean { return keyboard_isDown(code); }

    /** True during the frame in which the key went down (not for a key repeat). */
    public static function isPressed(code:int):Boolean { return keyboard_isPressed(code); }

    /** True during the frame in which the key was let go. */
    public static function isReleased(code:int):Boolean { return keyboard_isReleased(code); }

    /** True while the key is not held. */
    public static function isUp(code:int):Boolean { return !keyboard_isDown(code); }

    /**
     * The next character typed, as a Unicode code point, or 0 when there is none: call it until it says 0 to take all that was typed
     * since the last frame. It is what the keyboard layout makes of the keys (accents, shift, other alphabets), which the codes of the keys are not.
     */
    public static function nextChar():int { return keyboard_nextChar(); }

    private static native function keyboard_isDown(code:int):Boolean;
    private static native function keyboard_isPressed(code:int):Boolean;
    private static native function keyboard_isReleased(code:int):Boolean;
    private static native function keyboard_nextChar():int;
  }
}
