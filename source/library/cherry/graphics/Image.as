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

package cherry.graphics {
  import cherry.fs.FS;

  /**
   * A picture in memory: `width` x `height` pixels as RGBA bytes (`data`). Nothing here touches the GPU; make a
   * `Texture` from `data.pointer` to draw it.
   *
   * <pre>
   * var image:Image = Image.load("hero.png");
   * var texture:Texture = new Texture(gpu, image.data.pointer, image.width, image.height);
   * </pre>
   */
  public class Image {
    /** Width in pixels. */
    public var width:int;
    /** Height in pixels. */
    public var height:int;
    /** 4 bytes per pixel (red, green, blue, alpha), row after row from the top. */
    public var data:ByteArray;

    /** A transparent black image. */
    public function Image(width:int, height:int) {
      if (width < 1 || height < 1) { throw new RangeError("invalid image size " + width + "x" + height); }
      this.width = width;
      this.height = height;
      data = new ByteArray();
      data.length = width * height * 4;
    }

    /** Reads a PNG file. */
    public static function load(path:String):Image {
      return decodePng(FS.readBytes(path));
    }

    /** Frees the pixels. */
    public function dispose():void {
      data.dispose();
    }

    /**
     * Decodes a PNG (8 bits per channel: gray, gray with alpha, RGB, RGBA or palette; not interlaced).
     * Throws an Error that says what is wrong or unsupported.
     */
    public static function decodePng(src:ByteArray):Image {
      var at:int = src.pointer;
      var n:int = src.length;
      if (n < 8 || mem_load_u8(at) != 137 || mem_load_u8(at + 1) != 80 || mem_load_u8(at + 2) != 78 || mem_load_u8(at + 3) != 71) {
        throw new Error("not a PNG file");
      }
      var w:int = 0;
      var h:int = 0;
      var depth:int = 0;
      var kind:int = -1;
      var palette:ByteArray = null;
      var alphas:ByteArray = null;
      var idat:ByteArray = new ByteArray();
      var pos:int = 8;
      while (pos + 8 <= n) {
        var len:int = u32(at + pos);
        var type:String = tag(at + pos + 4);
        var body:int = at + pos + 8;
        if (len < 0 || pos + 12 + len > n) { throw new Error("truncated PNG"); }
        if (type == "IHDR") {
          w = u32(body);
          h = u32(body + 4);
          depth = mem_load_u8(body + 8);
          kind = mem_load_u8(body + 9);
          if (mem_load_u8(body + 12) != 0) { throw new Error("interlaced PNG is not supported"); }
        } else if (type == "PLTE") {
          palette = new ByteArray();
          palette.length = len;
          mem_copy(palette.pointer, body, len);
        } else if (type == "tRNS") {
          alphas = new ByteArray();
          alphas.length = len;
          mem_copy(alphas.pointer, body, len);
        } else if (type == "IDAT") {
          var old:int = idat.length;
          idat.length = old + len;
          mem_copy(idat.pointer + old, body, len);
        } else if (type == "IEND") {
          break;
        }
        pos += 12 + len;
      }
      if (kind < 0 || w < 1 || h < 1) { throw new Error("PNG without a header"); }
      if (depth != 8) { throw new Error("unsupported PNG: " + depth + " bits per channel (only 8)"); }
      var channels:int = kind == 0 ? 1 : kind == 2 ? 3 : kind == 3 ? 1 : kind == 4 ? 2 : kind == 6 ? 4 : 0;
      if (channels == 0) { throw new Error("unsupported PNG color type " + kind); }
      if (kind == 3 && palette == null) { throw new Error("PNG palette is missing"); }
      idat.uncompress();
      var stride:int = w * channels;
      if (idat.length < (stride + 1) * h) { throw new Error("PNG pixels are truncated"); }
      var raw:int = idat.pointer;
      unfilter(raw, stride, h, channels);
      var image:Image = new Image(w, h);
      var out:int = image.data.pointer;
      var y:int = 0;
      while (y < h) {
        var row:int = raw + y * (stride + 1) + 1;
        var dst:int = out + y * w * 4;
        var x:int = 0;
        while (x < w) {
          var p:int = row + x * channels;
          var d:int = dst + x * 4;
          if (kind == 6) {
            mem_store_u8(d, mem_load_u8(p));
            mem_store_u8(d + 1, mem_load_u8(p + 1));
            mem_store_u8(d + 2, mem_load_u8(p + 2));
            mem_store_u8(d + 3, mem_load_u8(p + 3));
          } else if (kind == 2) {
            mem_store_u8(d, mem_load_u8(p));
            mem_store_u8(d + 1, mem_load_u8(p + 1));
            mem_store_u8(d + 2, mem_load_u8(p + 2));
            mem_store_u8(d + 3, 255);
          } else if (kind == 0 || kind == 4) {
            var g:int = mem_load_u8(p);
            mem_store_u8(d, g);
            mem_store_u8(d + 1, g);
            mem_store_u8(d + 2, g);
            mem_store_u8(d + 3, kind == 4 ? mem_load_u8(p + 1) : 255);
          } else {
            var index:int = mem_load_u8(p);
            if (index * 3 + 2 >= palette.length) { throw new Error("PNG palette index out of range"); }
            mem_store_u8(d, mem_load_u8(palette.pointer + index * 3));
            mem_store_u8(d + 1, mem_load_u8(palette.pointer + index * 3 + 1));
            mem_store_u8(d + 2, mem_load_u8(palette.pointer + index * 3 + 2));
            mem_store_u8(d + 3, alphas != null && index < alphas.length ? mem_load_u8(alphas.pointer + index) : 255);
          }
          x += 1;
        }
        y += 1;
      }
      idat.dispose();
      if (palette != null) { palette.dispose(); }
      if (alphas != null) { alphas.dispose(); }
      return image;
    }

    private static function u32(p:int):int {
      return mem_load_u8(p) * 16777216 + mem_load_u8(p + 1) * 65536 + mem_load_u8(p + 2) * 256 + mem_load_u8(p + 3);
    }

    private static function tag(p:int):String {
      return String.fromCharCode(mem_load_u8(p), mem_load_u8(p + 1), mem_load_u8(p + 2), mem_load_u8(p + 3));
    }

    private static function unfilter(raw:int, stride:int, h:int, bpp:int):void {
      var y:int = 0;
      while (y < h) {
        var row:int = raw + y * (stride + 1);
        var filter:int = mem_load_u8(row);
        var cur:int = row + 1;
        var up:int = y > 0 ? raw + (y - 1) * (stride + 1) + 1 : 0;
        var i:int = 0;
        while (i < stride) {
          var a:int = i >= bpp ? mem_load_u8(cur + i - bpp) : 0;
          var b:int = y > 0 ? mem_load_u8(up + i) : 0;
          var c:int = i >= bpp && y > 0 ? mem_load_u8(up + i - bpp) : 0;
          var v:int = mem_load_u8(cur + i);
          if (filter == 1) { v += a; }
          else if (filter == 2) { v += b; }
          else if (filter == 3) { v += (a + b) >> 1; }
          else if (filter == 4) {
            var pa:int = Math.abs(b - c);
            var pb:int = Math.abs(a - c);
            var pc:int = Math.abs(a + b - c - c);
            v += pa <= pb && pa <= pc ? a : pb <= pc ? b : c;
          } else if (filter != 0) {
            throw new Error("PNG filter " + filter + " is not valid");
          }
          mem_store_u8(cur + i, v & 255);
          i += 1;
        }
        y += 1;
      }
    }
  }
}
