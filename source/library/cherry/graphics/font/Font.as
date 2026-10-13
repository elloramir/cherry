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
  import cherry.graphics.image.Image;
  import cherry.collections.Dictionary;
  import cherry.fs.FS;
  import cherry.fs.Path;

  /**
   * A bitmap font: an atlas image and the glyphs cut from it. It is plain data, built and measured without a GPU; `Batcher` is what
   * puts it on the screen. `Font.standard()` is the one that comes with Cherry; `Font.load` reads the text format of BMFont
   * (a `.fnt` file and its page image) and `Font.loadTrueType` draws a `.ttf` file at a size.
   *
   * <pre>
   * var font:Font = Font.load("assets/mono.fnt");
   * gfx.setFont(font);
   * gfx.print("score: " + score, 10, 10);
   * </pre>
   */
  public class Font {
    /** The size the glyphs were drawn at, in pixels. */
    public var size:int;
    /** Distance between two lines, in pixels. */
    public var lineHeight:int;
    /** Distance from the top of a line to the baseline. */
    public var base:int;
    /** The atlas. */
    public var image:Image;
    private var pages:Dictionary = new Dictionary();
    private var none:Glyph = new Glyph();
    private var pairs:Dictionary = new Dictionary();
    // the glyphs of the codes below 256 and the characters that have a kerning pair, which are the ones most text uses
    private var latin:Vector.<Glyph> = new Vector.<Glyph>(256, true);
    private var kerned:Vector.<Boolean> = new Vector.<Boolean>(256, true);
    private static var shared:Font;

    public function Font(image:Image, size:int, lineHeight:int, base:int) {
      this.image = image;
      this.size = size;
      this.lineHeight = lineHeight;
      this.base = base;
    }

    /** The default font: DejaVu Sans, anti-aliased, ASCII and Latin-1. */
    public static function standard():Font {
      if (shared == null) {
        var f:Font = new Font(Image.decode(base64(DefaultFont.atlas())), DefaultFont.SIZE, DefaultFont.LINE, DefaultFont.BASE);
        var g:Array = DefaultFont.glyphs().split(" ");
        var i:int = 0;
        while (i < g.length) {
          var v:Array = String(g[i]).split(":");
          f.addGlyph(int(v[0]), int(v[1]), int(v[2]), int(v[3]), int(v[4]), int(v[5]), int(v[6]), int(v[7]));
          i += 1;
        }
        var k:Array = DefaultFont.kerning().split(" ");
        i = 0;
        while (i < k.length) {
          var p:Array = String(k[i]).split(":");
          f.addKerning(int(p[0]), int(p[1]), int(p[2]));
          i += 1;
        }
        shared = f;
      }
      return shared;
    }

    /**
     * Draws a TrueType file (`.ttf`) at a size, see `TrueType.bake`: `size` is the height of an em in pixels, and the characters are
     * the printable ASCII ones. `extraLineGap` pixels are added between lines.
     */
    public static function loadTrueType(path:String, size:Number, extraLineGap:int = 0):Font {
      return TrueType.load(path).bake(size, 32, 126, extraLineGap);
    }

    /** Reads a BMFont text file (`.fnt`); the page image is read from the same folder. */
    public static function load(path:String):Font {
      var text:String = FS.readText(path);
      var page:String = null;
      var lines:Array = text.split("\n");
      var i:int = 0;
      while (i < lines.length) {
        var f:Object = fields(String(lines[i]));
        if (f.kind == "page") { page = f.file; }
        i += 1;
      }
      if (page == null) { throw new Error(path + ": the font has no page"); }
      return parse(text, Image.load(Path.join(Path.dirname(path), page)));
    }

    /** Builds a font from the text of a BMFont file and its page image. */
    public static function parse(text:String, image:Image):Font {
      var font:Font = null;
      var lines:Array = text.split("\n");
      var info:Object = null;
      var i:int = 0;
      while (i < lines.length) {
        var f:Object = fields(String(lines[i]));
        if (f.kind == "info") { info = f; }
        else if (f.kind == "common") {
          font = new Font(image, info == null ? int(f.lineHeight) : int(Math.abs(int(info.size))), int(f.lineHeight), int(f.base));
        } else if (f.kind == "char") {
          if (font == null) { throw new Error("the font has no common line"); }
          font.addGlyph(int(f.id), int(f.x), int(f.y), int(f.width), int(f.height), int(f.xoffset), int(f.yoffset), int(f.xadvance));
        } else if (f.kind == "kerning" && font != null) {
          font.addKerning(int(f.first), int(f.second), int(f.amount));
        }
        i += 1;
      }
      if (font == null) { throw new Error("the font has no common line"); }
      return font;
    }

    /** The glyph for a character code, or null when the font has none. */
    public function glyph(code:int):Glyph {
      if (code >= 0 && code < 256) { return latin[code]; }
      if (!pages.has(code >> 8)) { return null; }
      var page:Array = pages.get(code >> 8);
      var g:Glyph = page[code & 255];
      return g == none ? null : g;
    }

    /** How much closer (negative) or farther the second character goes after the first. */
    public function kerning(first:int, second:int):int {
      if (first >= 0 && first < 256 && !kerned[first]) { return 0; }
      var v:* = pairs.get(first * 65536 + second);
      return v == null ? 0 : int(v);
    }

    /** Registers a glyph. */
    public function addGlyph(id:int, x:int, y:int, width:int, height:int, xoffset:int, yoffset:int, xadvance:int):void {
      var g:Glyph = new Glyph();
      g.x = x;
      g.y = y;
      g.width = width;
      g.height = height;
      g.xoffset = xoffset;
      g.yoffset = yoffset;
      g.xadvance = xadvance;
      if (!pages.has(id >> 8)) {
        var fresh:Array = [];
        var k:int = 0;
        while (k < 256) {
          fresh.push(none);
          k += 1;
        }
        pages.set(id >> 8, fresh);
      }
      var page:Array = pages.get(id >> 8);
      page[id & 255] = g;
      if (id >= 0 && id < 256) { latin[id] = g; }
    }

    /** Registers a kerning pair. */
    public function addKerning(first:int, second:int, amount:int):void {
      pairs.set(first * 65536 + second, amount);
      if (first >= 0 && first < 256) { kerned[first] = true; }
    }

    /** Width in pixels of the widest line of `text` at `scale`. */
    public function measure(text:String, scale:Number = 1):Number {
      var widest:Number = 0;
      var lines:Array = text.split("\n");
      var i:int = 0;
      while (i < lines.length) {
        var w:Number = lineWidth(String(lines[i])) * scale;
        if (w > widest) { widest = w; }
        i += 1;
      }
      return widest;
    }

    /** Width in pixels of one line at scale 1. */
    public function lineWidth(line:String):Number {
      var w:Number = 0;
      var prev:int = 0;
      var i:int = 0;
      while (i < line.length) {
        var code:int = codeAt(line, i);
        var g:Glyph = glyph(code);
        if (g != null) {
          if (prev != 0) { w += kerning(prev, code); }
          w += g.xadvance;
        }
        prev = code;
        i += sizeAt(line, i);
      }
      return w;
    }

    /** The character that starts at byte `i` of a string: strings are UTF-8, so one character can take up to four bytes. */
    public static function codeAt(s:String, i:int):int {
      var b0:int = s.charCodeAt(i);
      var rest:int = s.length - i;
      if (b0 < 128) { return b0; }
      if ((b0 & 224) == 192 && rest >= 2) { return ((b0 & 31) << 6) | (s.charCodeAt(i + 1) & 63); }
      if ((b0 & 240) == 224 && rest >= 3) {
        return ((b0 & 15) << 12) | ((s.charCodeAt(i + 1) & 63) << 6) | (s.charCodeAt(i + 2) & 63);
      }
      if ((b0 & 248) == 240 && rest >= 4) {
        return ((b0 & 7) << 18) | ((s.charCodeAt(i + 1) & 63) << 12) | ((s.charCodeAt(i + 2) & 63) << 6) | (s.charCodeAt(i + 3) & 63);
      }
      return b0;
    }

    /** How many bytes the character that starts at byte `i` takes. */
    public static function sizeAt(s:String, i:int):int {
      var b0:int = s.charCodeAt(i);
      var rest:int = s.length - i;
      if (b0 < 128) { return 1; }
      if ((b0 & 224) == 192 && rest >= 2) { return 2; }
      if ((b0 & 240) == 224 && rest >= 3) { return 3; }
      if ((b0 & 248) == 240 && rest >= 4) { return 4; }
      return 1;
    }

    /** Frees the atlas. */
    public function dispose():void {
      image.dispose();
    }

    private static function fields(line:String):Object {
      var out:Object = {};
      var parts:Array = [];
      var cur:String = "";
      var quoted:Boolean = false;
      var i:int = 0;
      while (i < line.length) {
        var c:String = line.charAt(i);
        if (c == "\"") { quoted = !quoted; }
        else if ((c == " " || c == "\t" || c == "\r") && !quoted) {
          if (cur != "") { parts.push(cur); }
          cur = "";
        } else { cur += c; }
        i += 1;
      }
      if (cur != "") { parts.push(cur); }
      out.kind = parts.length > 0 ? parts[0] : "";
      i = 1;
      while (i < parts.length) {
        var kv:String = String(parts[i]);
        var eq:int = kv.indexOf("=");
        if (eq > 0) { out[kv.substr(0, eq)] = kv.substr(eq + 1); }
        i += 1;
      }
      return out;
    }

    private static function base64(s:String):ByteArray {
      var out:ByteArray = new ByteArray();
      var acc:int = 0;
      var bits:int = 0;
      var i:int = 0;
      while (i < s.length) {
        var code:int = s.charCodeAt(i);
        var v:int = code >= 65 && code <= 90 ? code - 65 : code >= 97 && code <= 122 ? code - 71 : code >= 48 && code <= 57 ? code + 4 : code == 43 ? 62 : code == 47 ? 63 : -1;
        if (v >= 0) {
          acc = (acc << 6) | v;
          bits += 6;
          if (bits >= 8) {
            bits -= 8;
            out.writeByte((acc >> bits) & 255);
            acc = acc & ((1 << bits) - 1);
          }
        }
        i += 1;
      }
      return out;
    }
  }
}
