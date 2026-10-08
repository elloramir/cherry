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

  /** Sizes, spacing and colors of the controls of a `GUI`. */
  public class Style {
    /** Color slots, for `colors`. */
    public static const TEXT:int = 0;
    public static const BORDER:int = 1;
    public static const WINDOW_BG:int = 2;
    public static const TITLE_BG:int = 3;
    public static const TITLE_TEXT:int = 4;
    public static const PANEL_BG:int = 5;
    public static const BUTTON:int = 6;
    public static const BUTTON_HOVER:int = 7;
    public static const BUTTON_FOCUS:int = 8;
    public static const BASE:int = 9;
    public static const BASE_HOVER:int = 10;
    public static const BASE_FOCUS:int = 11;
    public static const SCROLL_BASE:int = 12;
    public static const SCROLL_THUMB:int = 13;
    public static const ACCENT:int = 14;
    public static const ACCENT_HOVER:int = 15;

    /** The font of every text. */
    public var font:Font;
    /** Size of the text relative to the font's own size. */
    public var textScale:Number = 0.7;
    /** How much a frame's corners are rounded. */
    public var radius:Number = 5;
    /** Width of a control that has no width of its own. */
    public var controlWidth:Number = 96;
    /** Space between a control's edge and its content. */
    public var padding:Number = 6;
    /** Space between controls. */
    public var spacing:Number = 5;
    /** How far a tree node moves its content. */
    public var indent:Number = 20;
    /** Height of a window's title bar. */
    public var titleHeight:Number = 26;
    /** Height of the tab strip of a dock. */
    public var tabHeight:Number = 28;
    /** Space between the halves of a dock split, the handle that resizes them. */
    public var splitterSize:Number = 6;
    /** Smallest size of a dock region when there is room. */
    public var dockMin:Number = 80;
    /** Width of a scroll bar. */
    public var scrollbarSize:Number = 10;
    /** Smallest size of a slider's handle. */
    public var thumbSize:Number = 10;
    /** One color per slot above. */
    public var colors:Array;

    public function Style(font:Font) {
      this.font = font;
      colors = [
        Color.hex(0xdfe1ec), Color.hex(0x14161f), Color.hex(0x242638),
        Color.hex(0x1b1e2a), Color.hex(0xc8cbe0), Color.hex(0x202231),
        Color.hex(0x303241), Color.hex(0x3b3e57), Color.hex(0x4a4d70),
        Color.hex(0x181a26), Color.hex(0x1e2030), Color.hex(0x23263a),
        new Color(0, 0, 0, 0), Color.hex(0x4b4e68), Color.hex(0x8f8cf0),
        Color.hex(0xa5a3f5)
      ];
    }

    /** Height of one line of text. */
    public function get textHeight():Number { return font.lineHeight * textScale; }

    /** Width of `text`. */
    public function textWidth(text:String):Number { return font.lineWidth(text) * textScale; }
  }
}
