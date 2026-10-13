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
  import cherry.collections.Dictionary;
  import cherry.fs.FS;
  import cherry.graphics.image.Image;
  import cherry.graphics.packer.Packer;
  import cherry.graphics.packer.PackerItem;

  /** A glyph drawn at a size: its coverage (one byte a pixel, rows from the top) and where it goes from the pen (internal to TrueType). */
  internal class TrueTypeBitmap {
    public var width:int;
    public var height:int;
    public var xoffset:int;
    public var yoffset:int;
    public var coverage:ByteArray = new ByteArray();
  }

  /** The points of a glyph outline, in font units (internal to TrueType). */
  internal class TrueTypeOutline {
    public var xs:Array = [];
    public var ys:Array = [];
    public var on:Array = [];
    public var ends:Array = [];
  }

  /** Collects the edges of an outline and turns them into coverage by summing signed areas (internal to TrueType). */
  internal class TrueTypeRaster {
    private var w:int;
    private var h:int;
    private var area:Vector.<Number>;

    public function TrueTypeRaster(width:int, height:int) {
      w = width;
      h = height;
      area = new Vector.<Number>(width * height + height + 2, true);
    }

    /** An edge from (x0, y0) to (x1, y1) in pixels, the origin at the top-left corner. */
    public function line(x0:Number, y0:Number, x1:Number, y1:Number):void {
      if (y0 == y1) { return; }
      var dir:Number = 1;
      if (y0 > y1) {
        dir = -1;
        var tx:Number = x0;
        var ty:Number = y0;
        x0 = x1;
        y0 = y1;
        x1 = tx;
        y1 = ty;
      }
      var dxdy:Number = (x1 - x0) / (y1 - y0);
      var x:Number = x0;
      if (y0 < 0) { x -= y0 * dxdy; }
      var first:int = y0 < 0 ? 0 : int(y0);
      var last:int = Math.min(h, int(Math.ceil(y1)));
      for (var y:int = first; y < last; y++) {
        var row:int = y * (w + 1);
        var dy:Number = Math.min(y + 1, y1) - Math.max(y, y0);
        var next:Number = x + dxdy * dy;
        var d:Number = dy * dir;
        var xa:Number = x < next ? x : next;
        var xb:Number = x < next ? next : x;
        var xaFloor:Number = Math.floor(xa);
        var xai:int = int(xaFloor);
        var xbCeil:Number = Math.ceil(xb);
        var xbi:int = int(xbCeil);
        if (xbi <= xai + 1) {
          var mid:Number = 0.5 * (x + next) - xaFloor;
          area[row + xai] += d - d * mid;
          area[row + xai + 1] += d * mid;
        } else {
          var s:Number = 1 / (xb - xa);
          var xaFrac:Number = xa - xaFloor;
          var a0:Number = 0.5 * s * (1 - xaFrac) * (1 - xaFrac);
          var xbFrac:Number = xb - xbCeil + 1;
          var am:Number = 0.5 * s * xbFrac * xbFrac;
          area[row + xai] += d * a0;
          if (xbi == xai + 2) {
            area[row + xai + 1] += d * (1 - a0 - am);
          } else {
            var a1:Number = s * (1.5 - xaFrac);
            area[row + xai + 1] += d * (a1 - a0);
            for (var xi:int = xai + 2; xi < xbi - 1; xi++) { area[row + xi] += d * s; }
            var a2:Number = a1 + (xbi - xai - 3) * s;
            area[row + xbi - 1] += d * (1 - a2 - am);
          }
          area[row + xbi] += d * am;
        }
        x = next;
      }
    }

    /** Writes the coverage, 0 to 255, of every pixel into `out`. */
    public function fill(out:ByteArray):void {
      for (var y:int = 0; y < h; y++) {
        var sum:Number = 0;
        for (var x:int = 0; x < w; x++) {
          sum += area[y * (w + 1) + x];
          var c:Number = Math.abs(sum);
          out.writeByte(int(Math.min(c, 1) * 255 + 0.5));
        }
      }
    }
  }

  /**
   * A TrueType font file (.ttf) read for the outlines of its glyphs, which `bake` draws at a pixel size into a `Font`. The outlines
   * are not hinted: at the size a pixel font was drawn for, the glyphs come out crisp. Only fonts with `glyf` outlines work (not
   * OpenType with CFF), and composite glyphs placed by points are left empty.
   *
   * <pre>
   * var font:Font = TrueType.load("fonts/dogica.ttf").bake(8);
   * gfx.setFont(font);
   * gfx.print("hello", 10, 10);
   * </pre>
   */
  public class TrueType {
    /** Font units in an em. */
    public var unitsPerEm:int;
    /** Distance from the baseline to the top and to the bottom (negative) of the font, in font units. */
    public var ascent:int;
    public var descent:int;
    /** Extra space between lines, in font units. */
    public var lineGap:int;
    /** Number of glyphs. */
    public var glyphCount:int;

    private var bytes:ByteArray;
    private var tables:Object = {};
    private var longLoca:Boolean;
    private var metrics:int;
    private var cmap:int;
    private var cmapFormat:int;
    private var kern:Dictionary = new Dictionary();

    /** Reads a font file. */
    public static function load(path:String):TrueType {
      return parse(FS.readBytes(path));
    }

    /** Reads the contents of a font file. */
    public static function parse(bytes:ByteArray):TrueType {
      var font:TrueType = new TrueType();
      font.read(bytes);
      return font;
    }

    private function bad(why:String):void {
      throw new Error("not a usable TrueType font: " + why);
    }

    private function table(tag:String, required:Boolean = true):int {
      var at:* = tables[tag];
      if (at == undefined) {
        if (required) { bad("no '" + tag + "' table"); }
        return -1;
      }
      return int(at);
    }

    private function read(source:ByteArray):void {
      bytes = source;
      bytes.endian = Endian.BIG_ENDIAN;
      bytes.position = 0;
      if (bytes.length < 12) { bad("too short"); }
      var version:uint = bytes.readUnsignedInt();
      if (version != 0x00010000 && version != 0x74727565) { bad(version == 0x4F54544F ? "OpenType with CFF outlines" : "wrong version"); }
      var count:int = bytes.readUnsignedShort();
      bytes.position = 12;
      for (var i:int = 0; i < count; i++) {
        var tag:String = bytes.readUTFBytes(4);
        bytes.position += 4;
        tables[tag] = bytes.readUnsignedInt();
        bytes.position += 4;
      }
      bytes.position = table("head") + 18;
      unitsPerEm = bytes.readUnsignedShort();
      bytes.position = table("head") + 50;
      longLoca = bytes.readShort() != 0;
      bytes.position = table("maxp") + 4;
      glyphCount = bytes.readUnsignedShort();
      bytes.position = table("hhea") + 4;
      ascent = bytes.readShort();
      descent = bytes.readShort();
      lineGap = bytes.readShort();
      bytes.position = table("hhea") + 34;
      metrics = bytes.readUnsignedShort();
      table("hmtx");
      table("loca");
      table("glyf");
      readCmap();
      readKerning();
    }

    private function readCmap():void {
      var base:int = table("cmap");
      bytes.position = base + 2;
      var count:int = bytes.readUnsignedShort();
      var best:int = -1;
      var rank:int = -1;
      for (var i:int = 0; i < count; i++) {
        var platform:int = bytes.readUnsignedShort();
        var encoding:int = bytes.readUnsignedShort();
        var offset:int = bytes.readUnsignedInt();
        var at:int = bytes.position;
        bytes.position = base + offset;
        var format:int = bytes.readUnsignedShort();
        bytes.position = at;
        var score:int = -1;
        if (format == 12 && ((platform == 3 && encoding == 10) || platform == 0)) { score = 3; }
        else if (format == 4 && platform == 3 && encoding == 1) { score = 2; }
        else if (format == 4 && platform == 0) { score = 1; }
        if (score > rank) {
          rank = score;
          best = base + offset;
        }
      }
      if (best < 0) { bad("no Unicode character map"); }
      cmap = best;
      bytes.position = best;
      cmapFormat = bytes.readUnsignedShort();
    }

    private function readKerning():void {
      var at:int = table("kern", false);
      if (at < 0) { return; }
      bytes.position = at + 2;
      var subtables:int = bytes.readUnsignedShort();
      for (var s:int = 0; s < subtables; s++) {
        var start:int = bytes.position;
        bytes.position += 2;
        var length:int = bytes.readUnsignedShort();
        var coverage:int = bytes.readUnsignedShort();
        if ((coverage >> 8) == 0 && (coverage & 1) != 0) {
          var pairs:int = bytes.readUnsignedShort();
          bytes.position += 6;
          for (var p:int = 0; p < pairs; p++) {
            var left:int = bytes.readUnsignedShort();
            var right:int = bytes.readUnsignedShort();
            kern.set(left * 65536 + right, bytes.readShort());
          }
        }
        bytes.position = start + length;
      }
    }

    /** The glyph that draws the character `code`, or 0 (the "missing" glyph) when the font has none. */
    public function glyphIndex(code:int):int {
      if (cmapFormat == 12) {
        bytes.position = cmap + 12;
        var groups:int = bytes.readUnsignedInt();
        for (var g:int = 0; g < groups; g++) {
          var first:uint = bytes.readUnsignedInt();
          var last:uint = bytes.readUnsignedInt();
          var glyph:uint = bytes.readUnsignedInt();
          if (code >= first && code <= last) { return glyph + code - first; }
        }
        return 0;
      }
      bytes.position = cmap + 6;
      var segments:int = bytes.readUnsignedShort() / 2;
      var ends:int = cmap + 14;
      var starts:int = ends + segments * 2 + 2;
      var deltas:int = starts + segments * 2;
      var ranges:int = deltas + segments * 2;
      for (var i:int = 0; i < segments; i++) {
        bytes.position = ends + i * 2;
        if (code > bytes.readUnsignedShort()) { continue; }
        bytes.position = starts + i * 2;
        var start:int = bytes.readUnsignedShort();
        if (code < start) { return 0; }
        bytes.position = deltas + i * 2;
        var delta:int = bytes.readShort();
        bytes.position = ranges + i * 2;
        var range:int = bytes.readUnsignedShort();
        if (range == 0) { return (code + delta) & 0xFFFF; }
        bytes.position = ranges + i * 2 + range + (code - start) * 2;
        var index:int = bytes.readUnsignedShort();
        return index == 0 ? 0 : (index + delta) & 0xFFFF;
      }
      return 0;
    }

    /** How far the pen moves after the glyph, in font units. */
    public function advance(glyph:int):int {
      var at:int = table("hmtx") + (glyph < metrics ? glyph : metrics - 1) * 4;
      bytes.position = at;
      return bytes.readUnsignedShort();
    }

    /** How much closer (negative) or farther the second glyph goes after the first, in font units. */
    public function kerning(first:int, second:int):int {
      var v:* = kern.get(first * 65536 + second);
      return v == null ? 0 : int(v);
    }

    /** The scale (pixels per font unit) that makes an em `pixels` high. */
    public function scaleForEm(pixels:Number):Number {
      return pixels / unitsPerEm;
    }

    private function glyphOffset(glyph:int):int {
      var at:int = table("loca");
      if (longLoca) {
        bytes.position = at + glyph * 4;
        return bytes.readUnsignedInt();
      }
      bytes.position = at + glyph * 2;
      return bytes.readUnsignedShort() * 2;
    }

    // the outline of a glyph; a composite one is made of the outlines of its parts
    private function outline(glyph:int, depth:int):TrueTypeOutline {
      var out:TrueTypeOutline = new TrueTypeOutline();
      if (glyph < 0 || glyph >= glyphCount || depth > 8) { return out; }
      var from:int = glyphOffset(glyph);
      var to:int = glyphOffset(glyph + 1);
      if (to <= from) { return out; }
      bytes.position = table("glyf") + from;
      var contours:int = bytes.readShort();
      bytes.position += 8;
      if (contours >= 0) {
        readSimple(out, contours);
      } else {
        readComposite(out, depth);
      }
      return out;
    }

    private function readSimple(out:TrueTypeOutline, contours:int):void {
      var i:int;
      for (i = 0; i < contours; i++) { out.ends.push(bytes.readUnsignedShort()); }
      var points:int = contours == 0 ? 0 : int(out.ends[contours - 1]) + 1;
      var instructions:int = bytes.readUnsignedShort();
      bytes.position += instructions;
      var flags:Array = [];
      while (flags.length < points) {
        var flag:int = bytes.readUnsignedByte();
        flags.push(flag);
        if ((flag & 8) != 0) {
          var repeat:int = bytes.readUnsignedByte();
          while (repeat > 0) {
            flags.push(flag);
            repeat -= 1;
          }
        }
      }
      var v:int = 0;
      for (i = 0; i < points; i++) {
        var f:int = flags[i];
        if ((f & 2) != 0) {
          var dx:int = bytes.readUnsignedByte();
          v += (f & 16) != 0 ? dx : -dx;
        } else if ((f & 16) == 0) {
          v += bytes.readShort();
        }
        out.xs.push(v);
        out.on.push((f & 1) != 0);
      }
      v = 0;
      for (i = 0; i < points; i++) {
        var g:int = flags[i];
        if ((g & 4) != 0) {
          var dy:int = bytes.readUnsignedByte();
          v += (g & 32) != 0 ? dy : -dy;
        } else if ((g & 32) == 0) {
          v += bytes.readShort();
        }
        out.ys.push(v);
      }
    }

    private function readComposite(out:TrueTypeOutline, depth:int):void {
      var more:Boolean = true;
      while (more) {
        var flags:int = bytes.readUnsignedShort();
        var part:int = bytes.readUnsignedShort();
        var dx:Number = 0;
        var dy:Number = 0;
        if ((flags & 1) != 0) {
          dx = bytes.readShort();
          dy = bytes.readShort();
        } else {
          dx = bytes.readByte();
          dy = bytes.readByte();
        }
        if ((flags & 2) == 0) {
          dx = 0;
          dy = 0;
        }
        var a:Number = 1;
        var b:Number = 0;
        var c:Number = 0;
        var d:Number = 1;
        if ((flags & 8) != 0) {
          a = d = bytes.readShort() / 16384;
        } else if ((flags & 0x40) != 0) {
          a = bytes.readShort() / 16384;
          d = bytes.readShort() / 16384;
        } else if ((flags & 0x80) != 0) {
          a = bytes.readShort() / 16384;
          b = bytes.readShort() / 16384;
          c = bytes.readShort() / 16384;
          d = bytes.readShort() / 16384;
        }
        more = (flags & 0x20) != 0;
        var resume:int = bytes.position;
        var sub:TrueTypeOutline = outline(part, depth + 1);
        bytes.position = resume;
        var base:int = out.xs.length;
        for (var i:int = 0; i < sub.xs.length; i++) {
          var x:Number = sub.xs[i];
          var y:Number = sub.ys[i];
          out.xs.push(a * x + c * y + dx);
          out.ys.push(b * x + d * y + dy);
          out.on.push(sub.on[i]);
        }
        for (var e:int = 0; e < sub.ends.length; e++) { out.ends.push(base + int(sub.ends[e])); }
      }
    }

    /** Draws a glyph at `scale` (pixels per font unit, see `scaleForEm`). Null for a glyph with nothing to draw. */
    internal function render(glyph:int, scale:Number):TrueTypeBitmap {
      var o:TrueTypeOutline = outline(glyph, 0);
      if (o.xs.length == 0) { return null; }
      var minX:Number = o.xs[0];
      var maxX:Number = o.xs[0];
      var minY:Number = o.ys[0];
      var maxY:Number = o.ys[0];
      for (var i:int = 1; i < o.xs.length; i++) {
        if (o.xs[i] < minX) { minX = o.xs[i]; }
        if (o.xs[i] > maxX) { maxX = o.xs[i]; }
        if (o.ys[i] < minY) { minY = o.ys[i]; }
        if (o.ys[i] > maxY) { maxY = o.ys[i]; }
      }
      var bitmap:TrueTypeBitmap = new TrueTypeBitmap();
      bitmap.xoffset = int(Math.floor(minX * scale));
      bitmap.yoffset = int(Math.floor(-maxY * scale));
      bitmap.width = int(Math.ceil(maxX * scale)) - bitmap.xoffset;
      bitmap.height = int(Math.ceil(-minY * scale)) - bitmap.yoffset;
      if (bitmap.width < 1 || bitmap.height < 1) { return null; }
      var raster:TrueTypeRaster = new TrueTypeRaster(bitmap.width, bitmap.height);
      var start:int = 0;
      for (var c:int = 0; c < o.ends.length; c++) {
        contour(o, start, int(o.ends[c]), scale, bitmap.xoffset, bitmap.yoffset, raster);
        start = int(o.ends[c]) + 1;
      }
      raster.fill(bitmap.coverage);
      return bitmap;
    }

    // feeds the edges of a contour (points `from` to `to`) to the rasterizer, curves cut into short lines
    private function contour(o:TrueTypeOutline, from:int, to:int, scale:Number, ox:int, oy:int, raster:TrueTypeRaster):void {
      var px:Array = [];
      var py:Array = [];
      var on:Array = [];
      var i:int;
      for (i = from; i <= to; i++) {
        px.push(o.xs[i] * scale - ox);
        py.push(-o.ys[i] * scale - oy);
        on.push(o.on[i]);
      }
      var n:int = px.length;
      if (n < 2) { return; }
      var first:int = -1;
      for (i = 0; i < n; i++) {
        if (on[i]) {
          first = i;
          break;
        }
      }
      var qx:Array = [];
      var qy:Array = [];
      var qo:Array = [];
      if (first < 0) {
        qx.push((px[0] + px[n - 1]) / 2);
        qy.push((py[0] + py[n - 1]) / 2);
        qo.push(true);
        first = 0;
        for (i = 0; i < n; i++) {
          qx.push(px[i]);
          qy.push(py[i]);
          qo.push(false);
        }
      } else {
        for (i = 0; i < n; i++) {
          var k:int = (first + i) % n;
          qx.push(px[k]);
          qy.push(py[k]);
          qo.push(on[k]);
        }
      }
      var m:int = qx.length;
      qx.push(qx[0]);
      qy.push(qy[0]);
      qo.push(true);
      var cx:Number = qx[0];
      var cy:Number = qy[0];
      var at:int = 1;
      while (at <= m) {
        if (qo[at]) {
          raster.line(cx, cy, qx[at], qy[at]);
          cx = qx[at];
          cy = qy[at];
          at += 1;
        } else {
          var kx:Number = qx[at];
          var ky:Number = qy[at];
          var nx:Number;
          var ny:Number;
          if (qo[at + 1]) {
            nx = qx[at + 1];
            ny = qy[at + 1];
            at += 2;
          } else {
            nx = (kx + qx[at + 1]) / 2;
            ny = (ky + qy[at + 1]) / 2;
            at += 1;
          }
          curve(cx, cy, kx, ky, nx, ny, raster);
          cx = nx;
          cy = ny;
        }
      }
    }

    // a quadratic curve from (x0, y0) by the control (cx, cy) to (x1, y1), as short lines
    private function curve(x0:Number, y0:Number, cx:Number, cy:Number, x1:Number, y1:Number, raster:TrueTypeRaster):void {
      var dx:Number = x0 - 2 * cx + x1;
      var dy:Number = y0 - 2 * cy + y1;
      var steps:int = int(Math.min(32, Math.max(1, Math.ceil(Math.sqrt(Math.sqrt(dx * dx + dy * dy) * 2.5)))));
      var px:Number = x0;
      var py:Number = y0;
      for (var i:int = 1; i <= steps; i++) {
        var t:Number = i / steps;
        var u:Number = 1 - t;
        var x:Number = u * u * x0 + 2 * u * t * cx + t * t * x1;
        var y:Number = u * u * y0 + 2 * u * t * cy + t * t * y1;
        raster.line(px, py, x, y);
        px = x;
        py = y;
      }
    }

    /**
     * Draws the characters from `first` to `last` at a pixel size into a `Font`, in an atlas of white pixels whose alpha is
     * the coverage. `size` is the height of an em; `extraLineGap` pixels are added between lines.
     * Characters the font does not have are left out.
     */
    public function bake(size:Number, first:int = 32, last:int = 126, extraLineGap:int = 0):Font {
      var scale:Number = scaleForEm(size);
      var packer:Packer = new Packer();
      packer.padding = 1;
      packer.powerOfTwo = true;
      var drawn:Array = [];
      var codes:Array = [];
      var glyphs:Array = [];
      var code:int;
      for (code = first; code <= last; code++) {
        var glyph:int = glyphIndex(code);
        if (glyph == 0 && code != 0) { continue; }
        codes.push(code);
        glyphs.push(glyph);
        var bitmap:TrueTypeBitmap = render(glyph, scale);
        drawn.push(bitmap);
        if (bitmap != null) { packer.add(bitmap.width, bitmap.height, drawn.length - 1); }
      }
      if (packer.items.length == 0) { throw new Error("the font has no glyph to draw in the range"); }
      if (!packer.pack()) { throw new Error("the glyphs do not fit one atlas"); }
      var atlas:Image = new Image(packer.width, packer.height);
      var base:int = int(Math.round(ascent * scale));
      var lineHeight:int = int(Math.round((ascent - descent + lineGap) * scale)) + extraLineGap;
      var font:Font = new Font(atlas, int(Math.round(size)), lineHeight, base);
      var pixels:int = atlas.data.pointer;
      var k:int;
      for (k = 0; k < codes.length; k++) {
        var advance:int = int(Math.round(this.advance(int(glyphs[k])) * scale));
        var b:TrueTypeBitmap = drawn[k];
        if (b == null) {
          font.addGlyph(int(codes[k]), 0, 0, 0, 0, 0, 0, advance);
          continue;
        }
        var item:PackerItem = packer.find(k);
        for (var y:int = 0; y < b.height; y++) {
          for (var x:int = 0; x < b.width; x++) {
            var at:int = pixels + ((item.y + y) * atlas.width + item.x + x) * 4;
            __memStoreI32(at, 0x00FFFFFF | (b.coverage[y * b.width + x] << 24));
          }
        }
        font.addGlyph(int(codes[k]), item.x, item.y, b.width, b.height, b.xoffset, base + b.yoffset, advance);
      }
      for (var i:int = 0; i < codes.length; i++) {
        for (var j:int = 0; j < codes.length; j++) {
          var amount:int = int(Math.round(kerning(int(glyphs[i]), int(glyphs[j])) * scale));
          if (amount != 0) { font.addKerning(int(codes[i]), int(codes[j]), amount); }
        }
      }
      return font;
    }
  }
}
