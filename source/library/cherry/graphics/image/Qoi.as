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

  /**
   * QOI encoder and decoder (Quite OK Image format).
   */
  public class Qoi {
    /** Decodes a QOI file (3 or 4 channels, any size) into an RGBA Image. Throws an Error that says what is wrong. */
    public static function decode(src:ByteArray):Image {
      var at:int = src.pointer;
      var n:int = src.length;

      if (n < 14) { throw new Error("QOI file too small"); }

      if (__memLoadU8(at) != 113 || __memLoadU8(at + 1) != 111 || __memLoadU8(at + 2) != 105 || __memLoadU8(at + 3) != 102) {
        throw new Error("not a QOI file");
      }

      var w:int = u32(at + 4);
      var h:int = u32(at + 8);
      var channels:int = __memLoadU8(at + 12);
      var colorspace:int = __memLoadU8(at + 13);

      if (w < 1 || w > 20000 || h < 1 || h > 20000) {
        throw new Error("QOI width or height out of range");
      }

      if (channels != 3 && channels != 4) {
        throw new Error("QOI channels must be 3 or 4");
      }

      var image:Image = new Image(w, h);
      var out:int = image.data.pointer;
      var totalPixels:int = w * h;
      var pixelCount:int = 0;
      var pos:int = 14;

      var pxr:int = 0;
      var pxg:int = 0;
      var pxb:int = 0;
      var pxa:int = 255;

      var index:Array = new Array(64);
      var i:int = 0;
      while (i < 64) {
        index[i] = [0, 0, 0, 0];
        i += 1;
      }

      var run:int = 0;

      while (pixelCount < totalPixels) {
        if (run > 0) {
          run -= 1;
        } else {
          if (pos >= n) { throw new Error("QOI stream truncated"); }
          var b1:int = __memLoadU8(at + pos);
          pos += 1;

          if (b1 == 0xFE) {
            if (pos + 2 >= n) { throw new Error("QOI stream truncated"); }
            pxr = __memLoadU8(at + pos);
            pxg = __memLoadU8(at + pos + 1);
            pxb = __memLoadU8(at + pos + 2);
            pos += 3;
            var idx2:int = hashColor(pxr, pxg, pxb, pxa);
            index[idx2] = [pxr, pxg, pxb, pxa];
          } else if (b1 == 0xFF) {
            if (pos + 3 >= n) { throw new Error("QOI stream truncated"); }
            pxr = __memLoadU8(at + pos);
            pxg = __memLoadU8(at + pos + 1);
            pxb = __memLoadU8(at + pos + 2);
            pxa = __memLoadU8(at + pos + 3);
            pos += 4;
            var idx3:int = hashColor(pxr, pxg, pxb, pxa);
            index[idx3] = [pxr, pxg, pxb, pxa];
          } else if ((b1 & 0xC0) == 0x00) {
            var idx:int = b1 & 0x3F;
            var indexedColor:Array = index[idx];
            pxr = indexedColor[0];
            pxg = indexedColor[1];
            pxb = indexedColor[2];
            pxa = indexedColor[3];
          } else if ((b1 & 0xC0) == 0x40) {
            var dr:int = ((b1 >> 4) & 3) - 2;
            var dg:int = ((b1 >> 2) & 3) - 2;
            var db:int = (b1 & 3) - 2;
            pxr = (pxr + dr) & 0xFF;
            pxg = (pxg + dg) & 0xFF;
            pxb = (pxb + db) & 0xFF;
            var idx4:int = hashColor(pxr, pxg, pxb, pxa);
            index[idx4] = [pxr, pxg, pxb, pxa];
          } else if ((b1 & 0xC0) == 0x80) {
            if (pos >= n) { throw new Error("QOI stream truncated"); }
            var b2:int = __memLoadU8(at + pos);
            pos += 1;
            var dg2:int = (b1 & 0x3F) - 32;
            var drx:int = dg2 - 8 + ((b2 >> 4) & 0x0F);
            var dbx:int = dg2 - 8 + (b2 & 0x0F);
            pxr = (pxr + drx) & 0xFF;
            pxg = (pxg + dg2) & 0xFF;
            pxb = (pxb + dbx) & 0xFF;
            var idx5:int = hashColor(pxr, pxg, pxb, pxa);
            index[idx5] = [pxr, pxg, pxb, pxa];
          } else if ((b1 & 0xC0) == 0xC0) {
            run = b1 & 0x3F;
          }
        }

        var dst:int = out + pixelCount * 4;
        __memStoreU8(dst, pxr);
        __memStoreU8(dst + 1, pxg);
        __memStoreU8(dst + 2, pxb);
        __memStoreU8(dst + 3, pxa);

        pixelCount += 1;
      }

      if (pos + 8 > n) { throw new Error("QOI end marker missing (pos=" + pos + ", n=" + n + ")"); }
      var end0:int = __memLoadU8(at + pos);
      var end1:int = __memLoadU8(at + pos + 1);
      var end2:int = __memLoadU8(at + pos + 2);
      var end3:int = __memLoadU8(at + pos + 3);
      var end4:int = __memLoadU8(at + pos + 4);
      var end5:int = __memLoadU8(at + pos + 5);
      var end6:int = __memLoadU8(at + pos + 6);
      var end7:int = __memLoadU8(at + pos + 7);
      if (end0 != 0 || end1 != 0 || end2 != 0 || end3 != 0 || end4 != 0 || end5 != 0 || end6 != 0 || end7 != 1) {
        throw new Error("QOI end marker invalid (pos=" + pos + ", got [" + end0 + "," + end1 + "," + end2 + "," + end3 + "," + end4 + "," + end5 + "," + end6 + "," + end7 + "])");
      }

      return image;
    }

    /** The QOI file of `image` (4 channels, sRGB with linear alpha). */
    public static function encode(image:Image):ByteArray {
      var w:int = image.width;
      var h:int = image.height;
      var data:ByteArray = image.data;
      var at:int = data.pointer;

      var out:ByteArray = new ByteArray();
      out.length = 14 + w * h * 5 + 8;
      var outPtr:int = out.pointer;
      var pos:int = 0;

      __memStoreU8(outPtr + pos, 113);
      __memStoreU8(outPtr + pos + 1, 111);
      __memStoreU8(outPtr + pos + 2, 105);
      __memStoreU8(outPtr + pos + 3, 102);
      pos += 4;

      __memStoreU8(outPtr + pos, (w >> 24) & 0xFF);
      __memStoreU8(outPtr + pos + 1, (w >> 16) & 0xFF);
      __memStoreU8(outPtr + pos + 2, (w >> 8) & 0xFF);
      __memStoreU8(outPtr + pos + 3, w & 0xFF);
      pos += 4;

      __memStoreU8(outPtr + pos, (h >> 24) & 0xFF);
      __memStoreU8(outPtr + pos + 1, (h >> 16) & 0xFF);
      __memStoreU8(outPtr + pos + 2, (h >> 8) & 0xFF);
      __memStoreU8(outPtr + pos + 3, h & 0xFF);
      pos += 4;

      __memStoreU8(outPtr + pos, 4);
      pos += 1;
      __memStoreU8(outPtr + pos, 0);
      pos += 1;

      var index:Array = new Array(64);
      var i:int = 0;
      while (i < 64) {
        index[i] = [0, 0, 0, 0];
        i += 1;
      }

      var pxr:int = 0;
      var pxg:int = 0;
      var pxb:int = 0;
      var pxa:int = 255;
      var run:int = 0;
      var pixelCount:int = 0;
      var totalPixels:int = w * h;

      while (pixelCount < totalPixels) {
        var dataIdx:int = at + pixelCount * 4;
        var r:int = __memLoadU8(dataIdx);
        var g:int = __memLoadU8(dataIdx + 1);
        var b:int = __memLoadU8(dataIdx + 2);
        var a:int = __memLoadU8(dataIdx + 3);

        var isLastPixel:int = pixelCount == totalPixels - 1 ? 1 : 0;

        if (r == pxr && g == pxg && b == pxb && a == pxa) {
          run += 1;
          if (run == 62 || isLastPixel) {
            __memStoreU8(outPtr + pos, 0xC0 | (run - 1));
            pos += 1;
            run = 0;
          }
        } else {
          if (run > 0) {
            __memStoreU8(outPtr + pos, 0xC0 | (run - 1));
            pos += 1;
            run = 0;
          }

          var hashIdx:int = hashColor(r, g, b, a);
          var indexedColor:Array = index[hashIdx];

          if (indexedColor[0] == r && indexedColor[1] == g && indexedColor[2] == b && indexedColor[3] == a) {
            __memStoreU8(outPtr + pos, 0x00 | hashIdx);
            pos += 1;
          } else {
            index[hashIdx] = [r, g, b, a];

            if (a == pxa) {
              var dr:int = ((r - pxr + 128) & 255) - 128;
              var dg:int = ((g - pxg + 128) & 255) - 128;
              var db:int = ((b - pxb + 128) & 255) - 128;
              var drg:int = ((dr - dg + 128) & 255) - 128;
              var dbg:int = ((db - dg + 128) & 255) - 128;

              if (dr >= -2 && dr <= 1 && dg >= -2 && dg <= 1 && db >= -2 && db <= 1) {
                var byte:int = 0x40;
                byte |= ((dr + 2) & 3) << 4;
                byte |= ((dg + 2) & 3) << 2;
                byte |= (db + 2) & 3;
                __memStoreU8(outPtr + pos, byte);
                pos += 1;
              } else if (dg >= -32 && dg <= 31 && drg >= -8 && drg <= 7 && dbg >= -8 && dbg <= 7) {
                __memStoreU8(outPtr + pos, 0x80 | (dg + 32));
                __memStoreU8(outPtr + pos + 1, ((drg + 8) << 4) | (dbg + 8));
                pos += 2;
              } else {
                __memStoreU8(outPtr + pos, 0xFE);
                __memStoreU8(outPtr + pos + 1, r);
                __memStoreU8(outPtr + pos + 2, g);
                __memStoreU8(outPtr + pos + 3, b);
                pos += 4;
              }
            } else {
              __memStoreU8(outPtr + pos, 0xFF);
              __memStoreU8(outPtr + pos + 1, r);
              __memStoreU8(outPtr + pos + 2, g);
              __memStoreU8(outPtr + pos + 3, b);
              __memStoreU8(outPtr + pos + 4, a);
              pos += 5;
            }
          }
        }

        pxr = r;
        pxg = g;
        pxb = b;
        pxa = a;
        pixelCount += 1;
      }

      if (run > 0) {
        __memStoreU8(outPtr + pos, 0xC0 | (run - 1));
        pos += 1;
      }

      __memStoreU8(outPtr + pos, 0);
      __memStoreU8(outPtr + pos + 1, 0);
      __memStoreU8(outPtr + pos + 2, 0);
      __memStoreU8(outPtr + pos + 3, 0);
      __memStoreU8(outPtr + pos + 4, 0);
      __memStoreU8(outPtr + pos + 5, 0);
      __memStoreU8(outPtr + pos + 6, 0);
      __memStoreU8(outPtr + pos + 7, 1);
      pos += 8;

      out.length = pos;
      return out;
    }

    private static function u32(p:int):int {
      return (__memLoadU8(p) << 24) | (__memLoadU8(p + 1) << 16) | (__memLoadU8(p + 2) << 8) | __memLoadU8(p + 3);
    }

    private static function hashColor(r:int, g:int, b:int, a:int):int {
      return (r * 3 + g * 5 + b * 7 + a * 11) % 64;
    }
  }
}
