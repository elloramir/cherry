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

  /** Decodes a BMP file into an RGBA Image. Throws an Error that says what is wrong or unsupported. */
  public class Bmp {
    public static function decode(src:ByteArray):Image {
      var at:int = src.pointer;
      var n:int = src.length;
      if (n < 14 || __memLoadU8(at) != 66 || __memLoadU8(at + 1) != 77) {
        throw new Error("not a BMP file");
      }
      var fileSize:int = u32le(at + 2);
      var pixelOffset:int = u32le(at + 10);
      if (pixelOffset < 14 || pixelOffset > n) { throw new Error("data offset beyond the file"); }
      var headerSize:int = u32le(at + 14);
      if (headerSize != 40 && headerSize != 108 && headerSize != 124) {
        throw new Error("unsupported BMP header size " + headerSize);
      }
      var dibStart:int = at + 14;
      var w:int = i32le(dibStart + 4);
      var h:int = i32le(dibStart + 8);
      var planes:int = u16le(dibStart + 12);
      var bpp:int = u16le(dibStart + 14);
      var compression:int = u32le(dibStart + 16);
      var colorsUsed:int = u32le(dibStart + 32);
      if (w < 1 || w > 20000 || h == 0 || (h > 0 ? h : -h) > 20000) {
        throw new Error("invalid BMP dimensions");
      }
      if (planes != 1) { throw new Error("BMP planes must be 1"); }
      if (compression != 0 && compression != 3 && compression != 6) {
        throw new Error("unsupported BMP compression " + compression);
      }
      var topDown:Boolean = h < 0;
      var height:int = h > 0 ? h : -h;
      var paletteStart:int = dibStart + headerSize;
      var palette:ByteArray = null;
      var alphaMask:int = 0;
      var rMask:int = 0;
      var gMask:int = 0;
      var bMask:int = 0;
      if (bpp == 1 || bpp == 4 || bpp == 8) {
        if (compression != 0) { throw new Error("unsupported BMP compression " + compression); }
        var numColors:int = colorsUsed > 0 ? colorsUsed : (1 << bpp);
        palette = new ByteArray();
        palette.length = numColors * 4;
        if (paletteStart - at + numColors * 4 > n) { throw new Error("truncated BMP palette"); }
        __memCopy(palette.pointer, paletteStart, numColors * 4);
      } else if (bpp == 16) {
        if (compression == 0) {
          rMask = 0x7C00;
          gMask = 0x03E0;
          bMask = 0x001F;
          alphaMask = 0;
        } else {
          rMask = u32le(dibStart + 40);
          gMask = u32le(dibStart + 44);
          bMask = u32le(dibStart + 48);
          alphaMask = 0;
        }
      } else if (bpp == 24) {
        if (compression != 0) { throw new Error("unsupported BMP compression " + compression); }
      } else if (bpp == 32) {
        if (compression == 0) {
          rMask = 0x00FF0000;
          gMask = 0x0000FF00;
          bMask = 0x000000FF;
          alphaMask = headerSize > 40 ? u32le(dibStart + 52) : 0;
        } else {
          rMask = u32le(dibStart + 40);
          gMask = u32le(dibStart + 44);
          bMask = u32le(dibStart + 48);
          if (headerSize > 40 || compression == 6) {
            alphaMask = u32le(dibStart + 52);
          }
        }
      } else {
        throw new Error("unsupported BMP bits per pixel " + bpp);
      }
      var stride:int = ((w * bpp + 31) >> 5) * 4;
      if (pixelOffset + stride * height > n) { throw new Error("BMP pixel data is truncated"); }
      var image:Image = new Image(w, height);
      var out:int = image.data.pointer;
      var y:int = 0;
      while (y < height) {
        var rowIndex:int = topDown ? y : (height - 1 - y);
        var rowOffset:int = at + pixelOffset + rowIndex * stride;
        var dstRow:int = out + y * w * 4;
        var x:int = 0;
        if (bpp == 1) {
          while (x < w) {
            var bytePos:int = x >> 3;
            var bitPos:int = 7 - (x & 7);
            var byteVal:int = __memLoadU8(rowOffset + bytePos);
            var bit:int = (byteVal >> bitPos) & 1;
            var palIdx:int = bit;
            if (palIdx * 4 + 3 >= palette.length) { throw new Error("palette index out of range"); }
            var b:int = __memLoadU8(palette.pointer + palIdx * 4);
            var g:int = __memLoadU8(palette.pointer + palIdx * 4 + 1);
            var r:int = __memLoadU8(palette.pointer + palIdx * 4 + 2);
            var a:int = 255;
            __memStoreU8(dstRow + x * 4, r);
            __memStoreU8(dstRow + x * 4 + 1, g);
            __memStoreU8(dstRow + x * 4 + 2, b);
            __memStoreU8(dstRow + x * 4 + 3, a);
            x += 1;
          }
        } else if (bpp == 4) {
          while (x < w) {
            var bytePos4:int = x >> 1;
            var nibblePos:int = 1 - (x & 1);
            var byteVal4:int = __memLoadU8(rowOffset + bytePos4);
            var nib:int = (byteVal4 >> (nibblePos * 4)) & 15;
            var palIdx4:int = nib;
            if (palIdx4 * 4 + 3 >= palette.length) { throw new Error("palette index out of range"); }
            var b4:int = __memLoadU8(palette.pointer + palIdx4 * 4);
            var g4:int = __memLoadU8(palette.pointer + palIdx4 * 4 + 1);
            var r4:int = __memLoadU8(palette.pointer + palIdx4 * 4 + 2);
            var a4:int = 255;
            __memStoreU8(dstRow + x * 4, r4);
            __memStoreU8(dstRow + x * 4 + 1, g4);
            __memStoreU8(dstRow + x * 4 + 2, b4);
            __memStoreU8(dstRow + x * 4 + 3, a4);
            x += 1;
          }
        } else if (bpp == 8) {
          while (x < w) {
            var palIdx8:int = __memLoadU8(rowOffset + x);
            if (palIdx8 * 4 + 3 >= palette.length) { throw new Error("palette index out of range"); }
            var b8:int = __memLoadU8(palette.pointer + palIdx8 * 4);
            var g8:int = __memLoadU8(palette.pointer + palIdx8 * 4 + 1);
            var r8:int = __memLoadU8(palette.pointer + palIdx8 * 4 + 2);
            var a8:int = 255;
            __memStoreU8(dstRow + x * 4, r8);
            __memStoreU8(dstRow + x * 4 + 1, g8);
            __memStoreU8(dstRow + x * 4 + 2, b8);
            __memStoreU8(dstRow + x * 4 + 3, a8);
            x += 1;
          }
        } else if (bpp == 16) {
          while (x < w) {
            var pix16:int = u16le(rowOffset + x * 2);
            var r16:int = extractChannel(pix16, rMask);
            var g16:int = extractChannel(pix16, gMask);
            var b16:int = extractChannel(pix16, bMask);
            var a16:int = alphaMask != 0 ? extractChannel(pix16, alphaMask) : 255;
            __memStoreU8(dstRow + x * 4, r16);
            __memStoreU8(dstRow + x * 4 + 1, g16);
            __memStoreU8(dstRow + x * 4 + 2, b16);
            __memStoreU8(dstRow + x * 4 + 3, a16);
            x += 1;
          }
        } else if (bpp == 24) {
          while (x < w) {
            var b24:int = __memLoadU8(rowOffset + x * 3);
            var g24:int = __memLoadU8(rowOffset + x * 3 + 1);
            var r24:int = __memLoadU8(rowOffset + x * 3 + 2);
            __memStoreU8(dstRow + x * 4, r24);
            __memStoreU8(dstRow + x * 4 + 1, g24);
            __memStoreU8(dstRow + x * 4 + 2, b24);
            __memStoreU8(dstRow + x * 4 + 3, 255);
            x += 1;
          }
        } else if (bpp == 32) {
          while (x < w) {
            var pix32:int = u32le(rowOffset + x * 4);
            var r32:int = extractChannel(pix32, rMask);
            var g32:int = extractChannel(pix32, gMask);
            var b32:int = extractChannel(pix32, bMask);
            var a32:int = alphaMask != 0 ? extractChannel(pix32, alphaMask) : 255;
            __memStoreU8(dstRow + x * 4, r32);
            __memStoreU8(dstRow + x * 4 + 1, g32);
            __memStoreU8(dstRow + x * 4 + 2, b32);
            __memStoreU8(dstRow + x * 4 + 3, a32);
            x += 1;
          }
        }
        y += 1;
      }
      if (palette != null) { palette.dispose(); }
      return image;
    }

    public static function encode(image:Image):ByteArray {
      var w:int = image.width;
      var h:int = image.height;
      var stride:int = w * 4;
      var fileSize:int = 14 + 108 + h * stride;
      var result:ByteArray = new ByteArray();
      result.length = fileSize;
      var p:int = result.pointer;
      __memStoreU8(p, 66);
      __memStoreU8(p + 1, 77);
      storeU32le(p + 2, fileSize);
      storeU32le(p + 6, 0);
      storeU32le(p + 10, 122);
      storeU32le(p + 14, 108);
      storeI32le(p + 18, w);
      storeI32le(p + 22, h);
      storeU16le(p + 26, 1);
      storeU16le(p + 28, 32);
      storeU32le(p + 30, 3);
      storeU32le(p + 34, h * stride);
      storeU32le(p + 38, 0);
      storeU32le(p + 42, 0);
      storeU32le(p + 46, 0);
      storeU32le(p + 50, 0);
      storeU32le(p + 54, 0x00FF0000);
      storeU32le(p + 58, 0x0000FF00);
      storeU32le(p + 62, 0x000000FF);
      storeU32le(p + 66, 0xFF000000);
      storeU32le(p + 70, 0x73524742);
      var i:int = 74;
      while (i < 122) {
        __memStoreU8(p + i, 0);
        i += 1;
      }
      var dataStart:int = p + 122;
      var y:int = 0;
      while (y < h) {
        var srcRow:int = image.data.pointer + (h - 1 - y) * w * 4;
        var dstRow:int = dataStart + y * stride;
        var x:int = 0;
        while (x < w) {
          var r:int = __memLoadU8(srcRow + x * 4);
          var g:int = __memLoadU8(srcRow + x * 4 + 1);
          var b:int = __memLoadU8(srcRow + x * 4 + 2);
          var a:int = __memLoadU8(srcRow + x * 4 + 3);
          __memStoreU8(dstRow + x * 4, b);
          __memStoreU8(dstRow + x * 4 + 1, g);
          __memStoreU8(dstRow + x * 4 + 2, r);
          __memStoreU8(dstRow + x * 4 + 3, a);
          x += 1;
        }
        y += 1;
      }
      return result;
    }

    private static function u16le(p:int):int {
      return __memLoadU8(p) + (__memLoadU8(p + 1) << 8);
    }

    private static function u32le(p:int):int {
      return __memLoadU8(p) + (__memLoadU8(p + 1) << 8) + (__memLoadU8(p + 2) << 16) + (__memLoadU8(p + 3) << 24);
    }

    private static function i32le(p:int):int {
      var val:int = u32le(p);
      if (val >= 2147483648) { return val - 4294967296; }
      return val;
    }

    private static function storeU16le(p:int, v:int):void {
      __memStoreU8(p, v & 255);
      __memStoreU8(p + 1, (v >> 8) & 255);
    }

    private static function storeU32le(p:int, v:int):void {
      __memStoreU8(p, v & 255);
      __memStoreU8(p + 1, (v >> 8) & 255);
      __memStoreU8(p + 2, (v >> 16) & 255);
      __memStoreU8(p + 3, (v >> 24) & 255);
    }

    private static function storeI32le(p:int, v:int):void {
      if (v < 0) { v = v + 4294967296; }
      storeU32le(p, v);
    }

    private static function extractChannel(pix:int, mask:int):int {
      if (mask == 0) { return 0; }
      var m:uint = uint(mask);
      var bit:int = 0;
      while ((m & 1) == 0) {
        m = m >>> 1;
        bit += 1;
      }
      var v:uint = (uint(pix) & uint(mask)) >>> bit;
      return int(v * 255 / m);
    }
  }
}
