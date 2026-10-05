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
  import cherry.graphics.Color;
  import cherry.graphics.Font;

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

    /** The font of every text. */
    public var font:Font;
    /** Size of the text relative to the font's own size. */
    public var textScale:Number = 0.7;
    /** Width of a control that has no width of its own. */
    public var controlWidth:Number = 96;
    /** Space between a control's edge and its content. */
    public var padding:Number = 5;
    /** Space between controls. */
    public var spacing:Number = 4;
    /** How far a tree node moves its content. */
    public var indent:Number = 22;
    /** Height of a window's title bar. */
    public var titleHeight:Number = 24;
    /** Width of a scroll bar. */
    public var scrollbarSize:Number = 12;
    /** Smallest size of a slider's handle. */
    public var thumbSize:Number = 10;
    /** One color per slot above. */
    public var colors:Array;

    public function Style(font:Font) {
      this.font = font;
      colors = [
        new Color(0.902, 0.902, 0.902, 1), new Color(0.098, 0.098, 0.098, 1), new Color(0.196, 0.196, 0.196, 1),
        new Color(0.098, 0.098, 0.098, 1), new Color(0.941, 0.941, 0.941, 1), new Color(0, 0, 0, 0),
        new Color(0.294, 0.294, 0.294, 1), new Color(0.373, 0.373, 0.373, 1), new Color(0.451, 0.451, 0.451, 1),
        new Color(0.118, 0.118, 0.118, 1), new Color(0.137, 0.137, 0.137, 1), new Color(0.157, 0.157, 0.157, 1),
        new Color(0.169, 0.169, 0.169, 1), new Color(0.118, 0.118, 0.118, 1)
      ];
    }

    /** Height of one line of text. */
    public function get textHeight():Number { return font.lineHeight * textScale; }

    /** Width of `text`. */
    public function textWidth(text:String):Number { return font.lineWidth(text) * textScale; }
  }
}
