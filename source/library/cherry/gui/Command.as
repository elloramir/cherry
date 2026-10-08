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

package cherry.gui {
  import cherry.graphics.font.Font;
  import cherry.graphics.Color;

  /** One drawing instruction produced by a `GUI` frame; `Batcher.gui` carries them out. */
  public class Command {
    /** Restricts the following commands to the rectangle (x, y, w, h); a huge one means no restriction. */
    public static const CLIP:int = 0;
    /** A filled rectangle (x, y, w, h) in `color`, its corners rounded by `radius` when that is above 0. */
    public static const RECT:int = 1;
    /** `text` with its top-left corner at (x, y), in `font` at `scale`. */
    public static const TEXT:int = 2;
    /** The icon `icon` (one of the `GUI.ICON_*` values) fitted in the rectangle (x, y, w, h). */
    public static const ICON:int = 3;

    public var type:int;
    public var x:Number;
    public var y:Number;
    public var w:Number;
    public var h:Number;
    public var color:Color;
    public var text:String;
    public var font:Font;
    public var scale:Number;
    public var icon:int;
    public var radius:Number = 0;
  }
}
