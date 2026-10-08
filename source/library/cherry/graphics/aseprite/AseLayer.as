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

package cherry.graphics.aseprite {
  /** A layer of an Aseprite file (an image layer, a group or a tilemap). */
  public class AseLayer {
    public static const NORMAL:int = 0;
    public static const MULTIPLY:int = 1;
    public static const SCREEN:int = 2;
    public static const OVERLAY:int = 3;
    public static const DARKEN:int = 4;
    public static const LIGHTEN:int = 5;
    public static const COLOR_DODGE:int = 6;
    public static const COLOR_BURN:int = 7;
    public static const HARD_LIGHT:int = 8;
    public static const SOFT_LIGHT:int = 9;
    public static const DIFFERENCE:int = 10;
    public static const EXCLUSION:int = 11;
    public static const HUE:int = 12;
    public static const SATURATION:int = 13;
    public static const COLOR:int = 14;
    public static const LUMINOSITY:int = 15;
    public static const ADDITION:int = 16;
    public static const SUBTRACT:int = 17;
    public static const DIVIDE:int = 18;

    /** Layer types. */
    public static const IMAGE:int = 0;
    public static const GROUP:int = 1;
    public static const TILEMAP:int = 2;

    public var name:String = "";
    /** Bit flags: 1 visible, 2 editable, 4 movement locked, 8 background, 16 prefer linked cels, 32 collapsed, 64 reference. */
    public var flags:int;
    /** IMAGE, GROUP or TILEMAP. */
    public var type:int;
    /** Nesting depth: 0 for layers at the top, the group's level plus one inside a group. */
    public var level:int;
    /** One of the blend mode constants. */
    public var blend:int;
    /** 0 to 255. */
    public var opacity:int = 255;
    /** Index of the tileset for a tilemap layer. */
    public var tileset:int = -1;
    public var userData:String = "";
    public var userColor:uint;

    public function get visible():Boolean { return (flags & 1) != 0; }
    public function get isBackground():Boolean { return (flags & 8) != 0; }
    public function get isGroup():Boolean { return type == GROUP; }
    public function get isTilemap():Boolean { return type == TILEMAP; }
  }
}
