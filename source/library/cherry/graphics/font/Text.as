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

package cherry.graphics.font {
  import cherry.graphics.Color;
  /**
   * A piece of text laid out with a font: line breaks, word wrapping, alignment, scale, and optional shadow and outline.
   * It measures itself (`width`, `height`) and is drawn by `Batcher.text`; the layout is redone only when something changes.
   *
   * <pre>
   * var t:Text = new Text(font, "A long line that has to wrap", 200, Text.CENTER);
   * t.shadow = new Color(0, 0, 0, 0.6);
   * gfx.setColor(new Color(1, 1, 1));
   * gfx.text(t, 20, 20);
   * </pre>
   */
  public class Text {
    /** Alignment: lines start at the left edge. */
    public static const LEFT:int = 0;
    /** Alignment: lines are centered. */
    public static const CENTER:int = 1;
    /** Alignment: lines end at the right edge. */
    public static const RIGHT:int = 2;

    /** The font. */
    public var font:Font;
    /** Color of the shadow, or null for none. */
    public var shadow:Color;
    /** How far the shadow is from the text. */
    public var shadowX:Number = 1;
    public var shadowY:Number = 1;
    /** Color of the outline, or null for none. */
    public var outline:Color;
    /** Thickness of the outline in pixels. */
    public var outlineSize:Number = 1;

    private var str:String;
    private var wrapWidth:Number;
    private var alignment:int;
    private var factor:Number;
    private var dirty:Boolean = true;
    private var rows:Array = [];
    private var w:Number = 0;
    private var h:Number = 0;

    public function Text(font:Font, text:String = "", wrap:Number = 0, align:int = 0, scale:Number = 1) {
      this.font = font;
      str = text;
      wrapWidth = wrap;
      alignment = align;
      factor = scale;
    }

    /** The text; "\n" starts a new line. */
    public function get text():String { return str; }
    public function set text(v:String):void { str = v; dirty = true; }

    /** Width in pixels at which lines wrap, or 0 to wrap only at "\n". */
    public function get wrap():Number { return wrapWidth; }
    public function set wrap(v:Number):void { wrapWidth = v; dirty = true; }

    /** LEFT, CENTER or RIGHT: how lines sit inside the wrap width (or inside the widest line). */
    public function get align():int { return alignment; }
    public function set align(v:int):void { alignment = v; }

    /** Size relative to the font's own size. */
    public function get scale():Number { return factor; }
    public function set scale(v:Number):void { factor = v; dirty = true; }

    /** Width of the text box in pixels: the wrap width, or the widest line. */
    public function get width():Number {
      layout();
      return wrapWidth > 0 ? wrapWidth : w;
    }

    /** Height in pixels. */
    public function get height():Number {
      layout();
      return h;
    }

    /** Number of lines after wrapping. */
    public function get lineCount():int {
      layout();
      return rows.length;
    }

    /** The text of one line after wrapping. */
    public function line(i:int):String {
      layout();
      return String(rows[i]);
    }

    /** Where line `i` starts, from the left edge of the text box, given the alignment. */
    public function lineOffset(i:int):Number {
      layout();
      var free:Number = width - font.lineWidth(String(rows[i])) * factor;
      return alignment == CENTER ? free / 2 : alignment == RIGHT ? free : 0;
    }

    private function layout():void {
      if (!dirty) { return; }
      dirty = false;
      rows = [];
      var hard:Array = str.split("\n");
      var limit:Number = wrapWidth > 0 && factor > 0 ? wrapWidth / factor : 0;
      var i:int = 0;
      while (i < hard.length) {
        if (limit <= 0) { rows.push(String(hard[i])); }
        else { wrapLine(String(hard[i]), limit); }
        i += 1;
      }
      w = 0;
      i = 0;
      while (i < rows.length) {
        var lw:Number = font.lineWidth(String(rows[i])) * factor;
        if (lw > w) { w = lw; }
        i += 1;
      }
      h = rows.length * font.lineHeight * factor;
    }

    private function wrapLine(line:String, limit:Number):void {
      var words:Array = line.split(" ");
      var cur:String = "";
      var i:int = 0;
      while (i < words.length) {
        var word:String = String(words[i]);
        var joined:String = cur == "" ? word : cur + " " + word;
        if (font.lineWidth(joined) <= limit) {
          cur = joined;
        } else {
          if (cur != "") { rows.push(cur); }
          cur = "";
          while (font.lineWidth(word) > limit && word.length > 1) {
            var cut:int = Font.sizeAt(word, 0);
            while (cut < word.length && font.lineWidth(word.substr(0, cut + Font.sizeAt(word, cut))) <= limit) { cut += Font.sizeAt(word, cut); }
            rows.push(word.substr(0, cut));
            word = word.substr(cut);
          }
          cur = word;
        }
        i += 1;
      }
      rows.push(cur);
    }
  }
}
