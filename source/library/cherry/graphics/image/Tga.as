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


package cherry.graphics.image {

  /** Reads and writes Targa (.tga) pictures. */
  public class Tga {
    /**
     * Decodes a TGA file: color-mapped, true color or gray, raw or run-length encoded, 8 to 32 bits per pixel, any origin.
     * Throws an Error that says what is wrong or unsupported.
     */
    public static function decode(src:ByteArray):Image {
      var at:int = src.pointer;
      var n:int = src.length;
      if (n < 18) { throw new Error("TGA data is truncated"); }
      var idLen:int = __memLoadU8(at);
      var mapType:int = __memLoadU8(at + 1);
      var type:int = __memLoadU8(at + 2);
      var mapFirst:int = u16(at + 3);
      var mapLen:int = u16(at + 5);
      var mapBits:int = __memLoadU8(at + 7);
      var w:int = u16(at + 12);
      var h:int = u16(at + 14);
      var depth:int = __memLoadU8(at + 16);
      var desc:int = __memLoadU8(at + 17);
      if (type != 1 && type != 2 && type != 3 && type != 9 && type != 10 && type != 11) { throw new Error("unsupported TGA image type " + type); }
      if (w < 1 || w > 20000 || h < 1 || h > 20000) { throw new Error("TGA image size is invalid"); }
      if (depth == 15) { depth = 16; }
      if (depth != 8 && depth != 16 && depth != 24 && depth != 32) { throw new Error("unsupported TGA pixel depth " + depth); }
      var mapped:Boolean = type == 1 || type == 9;
      var gray:Boolean = type == 3 || type == 11;
      var alphaBits:int = desc & 15;
      var pos:int = 18 + idLen;
      var palette:ByteArray = null;
      if (mapType == 1) {
        if (mapBits == 15) { mapBits = 16; }
        if (mapBits != 16 && mapBits != 24 && mapBits != 32) { throw new Error("unsupported TGA color map entry size " + mapBits); }
        var entry:int = mapBits >> 3;
        if (pos + mapLen * entry > n) { throw new Error("TGA data is truncated"); }
        palette = new ByteArray();
        palette.length = mapLen * 4 + 4;
        var k:int = 0;
        while (k < mapLen) {
          color(at + pos + k * entry, mapBits, alphaBits, palette.pointer + k * 4);
          k += 1;
        }
        pos += mapLen * entry;
      }
      if (mapped && (palette == null || depth != 8)) { throw new Error("unsupported TGA: a color-mapped image needs a color map and 8 bit indexes"); }
      var bytes:int = depth >> 3;
      var image:Image = new Image(w, h);
      var out:int = image.data.pointer;
      var total:int = w * h;
      var done:int = 0;
      var rle:Boolean = type >= 9;
      var runLeft:int = 0;
      var rawLeft:int = 0;
      var runAt:int = 0;
      var flipX:Boolean = (desc & 16) != 0;
      var top:Boolean = (desc & 32) != 0;
      var failed:String = null;
      while (done < total && failed == null) {
        var p:int;
        if (rle) {
          if (runLeft == 0 && rawLeft == 0) {
            if (pos >= n) { failed = "TGA data is truncated"; break; }
            var head:int = __memLoadU8(at + pos);
            pos += 1;
            if ((head & 128) != 0) {
              runLeft = (head & 127) + 1;
              if (pos + bytes > n) { failed = "TGA data is truncated"; break; }
              runAt = pos;
              pos += bytes;
            } else {
              rawLeft = (head & 127) + 1;
            }
          }
          if (runLeft > 0) {
            p = runAt;
            runLeft -= 1;
          } else {
            if (pos + bytes > n) { failed = "TGA data is truncated"; break; }
            p = pos;
            pos += bytes;
            rawLeft -= 1;
          }
        } else {
          if (pos + bytes > n) { failed = "TGA data is truncated"; break; }
          p = pos;
          pos += bytes;
        }
        var y:int = done / w;
        var x:int = done - y * w;
        var dst:int = out + ((top ? y : h - 1 - y) * w + (flipX ? w - 1 - x : x)) * 4;
        if (mapped) {
          var index:int = __memLoadU8(at + p) - mapFirst;
          if (index < 0 || index >= mapLen) { failed = "TGA palette index out of range"; break; }
          __memCopy(dst, palette.pointer + index * 4, 4);
        } else if (gray) {
          var g:int = __memLoadU8(at + p);
          __memStoreU8(dst, g);
          __memStoreU8(dst + 1, g);
          __memStoreU8(dst + 2, g);
          __memStoreU8(dst + 3, depth == 16 ? __memLoadU8(at + p + 1) : 255);
        } else {
          color(at + p, depth, alphaBits, dst);
        }
        done += 1;
      }
      if (palette != null) { palette.dispose(); }
      if (failed != null) {
        image.dispose();
        throw new Error(failed);
      }
      return image;
    }

    /** The TGA file of `image`: uncompressed, 32 bits per pixel with alpha, origin at the top left. */
    public static function encode(image:Image):ByteArray {
      var w:int = image.width;
      var h:int = image.height;
      var out:ByteArray = new ByteArray();
      out.length = 18 + w * h * 4;
      var p:int = out.pointer;
      __memStoreU8(p + 2, 2);
      __memStoreU8(p + 12, w & 255);
      __memStoreU8(p + 13, (w >> 8) & 255);
      __memStoreU8(p + 14, h & 255);
      __memStoreU8(p + 15, (h >> 8) & 255);
      __memStoreU8(p + 16, 32);
      __memStoreU8(p + 17, 40);
      var s:int = image.data.pointer;
      var d:int = p + 18;
      var i:int = 0;
      while (i < w * h) {
        __memStoreU8(d, __memLoadU8(s + 2));
        __memStoreU8(d + 1, __memLoadU8(s + 1));
        __memStoreU8(d + 2, __memLoadU8(s));
        __memStoreU8(d + 3, __memLoadU8(s + 3));
        s += 4;
        d += 4;
        i += 1;
      }
      return out;
    }

    private static function color(p:int, bits:int, alphaBits:int, dst:int):void {
      if (bits == 16) {
        var v:int = u16(p);
        __memStoreU8(dst, (((v >> 10) & 31) * 255) / 31);
        __memStoreU8(dst + 1, (((v >> 5) & 31) * 255) / 31);
        __memStoreU8(dst + 2, ((v & 31) * 255) / 31);
        __memStoreU8(dst + 3, alphaBits > 0 && (v & 32768) == 0 ? 0 : 255);
      } else {
        __memStoreU8(dst, __memLoadU8(p + 2));
        __memStoreU8(dst + 1, __memLoadU8(p + 1));
        __memStoreU8(dst + 2, __memLoadU8(p));
        __memStoreU8(dst + 3, bits == 32 && alphaBits > 0 ? __memLoadU8(p + 3) : 255);
      }
    }

    private static function u16(p:int):int {
      return __memLoadU8(p) + __memLoadU8(p + 1) * 256;
    }
  }
}
