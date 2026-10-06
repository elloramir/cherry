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

  public class Png {
    private static var crc32_table:Vector.<int> = null;

    public static function decode(src:ByteArray):Image {
      var at:int = src.pointer;
      var n:int = src.length;
      if (n < 8 || mem_load_u8(at) != 137 || mem_load_u8(at + 1) != 80 || mem_load_u8(at + 2) != 78 || mem_load_u8(at + 3) != 71) {
        throw new Error("not a PNG file");
      }
      if (mem_load_u8(at + 4) != 13 || mem_load_u8(at + 5) != 10 || mem_load_u8(at + 6) != 26 || mem_load_u8(at + 7) != 10) {
        throw new Error("not a PNG file");
      }
      var w:int = 0;
      var h:int = 0;
      var depth:int = 0;
      var kind:int = -1;
      var interlace:int = 0;
      var palette:ByteArray = null;
      var trns:ByteArray = null;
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
          interlace = mem_load_u8(body + 12);
          if (w < 1 || w > 20000 || h < 1 || h > 20000) { throw new Error("unsupported PNG: invalid dimensions"); }
          if (kind < 0 || kind > 6) { throw new Error("unsupported PNG color type " + kind); }
          validateColorDepth(kind, depth);
        } else if (type == "PLTE") {
          palette = new ByteArray();
          palette.length = len;
          mem_copy(palette.pointer, body, len);
        } else if (type == "tRNS") {
          trns = new ByteArray();
          trns.length = len;
          mem_copy(trns.pointer, body, len);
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
      if (kind == 3 && palette == null) { throw new Error("PNG palette is missing"); }
      idat.uncompress();
      if (interlace == 0) {
        return decodePlain(w, h, depth, kind, palette, trns, idat);
      } else if (interlace == 1) {
        return decodeInterlaced(w, h, depth, kind, palette, trns, idat);
      } else {
        throw new Error("unsupported PNG: invalid interlace method");
      }
    }

    private static function decodePlain(w:int, h:int, depth:int, kind:int, palette:ByteArray, trns:ByteArray, idat:ByteArray):Image {
      var channels:int = getChannels(kind);
      var bytesPerPixel:int = Math.max(1, depth * channels / 8);
      var stride:int = Math.ceil(w * depth * channels / 8.0);
      if (idat.length < (stride + 1) * h) { throw new Error("PNG pixels are truncated"); }
      var raw:int = idat.pointer;
      unfilter(raw, stride, h, bytesPerPixel);
      var image:Image = new Image(w, h);
      var out:int = image.data.pointer;
      convertRaw(raw, stride, w, h, depth, kind, palette, trns, out);
      idat.dispose();
      if (palette != null) { palette.dispose(); }
      if (trns != null) { trns.dispose(); }
      return image;
    }

    private static function decodeInterlaced(w:int, h:int, depth:int, kind:int, palette:ByteArray, trns:ByteArray, idat:ByteArray):Image {
      var channels:int = getChannels(kind);
      var image:Image = new Image(w, h);
      var out:int = image.data.pointer;
      var idatPtr:int = idat.pointer;
      var idatLen:int = idat.length;
      var consumed:int = 0;
      var passNum:int = 0;
      var adam7Passes:Vector.<Object> = getAdam7Passes();
      while (passNum < 7) {
        var pass:Object = adam7Passes[passNum];
        var x0:int = pass.x0;
        var y0:int = pass.y0;
        var dx:int = pass.dx;
        var dy:int = pass.dy;
        var pw:int = Math.ceil((w - x0) / dx);
        var ph:int = Math.ceil((h - y0) / dy);
        if (pw > 0 && ph > 0) {
          var pBytesPerPixel:int = Math.max(1, depth * channels / 8);
          var pStride:int = Math.ceil(pw * depth * channels / 8.0);
          var passDataSize:int = (pStride + 1) * ph;
          if (consumed + passDataSize > idatLen) { throw new Error("PNG pixels are truncated"); }
          var passRaw:int = idatPtr + consumed;
          unfilter(passRaw, pStride, ph, pBytesPerPixel);
          scatterPassPixels(passRaw, pStride, pw, ph, x0, y0, dx, dy, w, depth, kind, palette, trns, out);
          consumed += passDataSize;
        }
        passNum += 1;
      }
      idat.dispose();
      if (palette != null) { palette.dispose(); }
      if (trns != null) { trns.dispose(); }
      return image;
    }

    private static function getChannels(kind:int):int {
      return kind == 0 ? 1 : kind == 2 ? 3 : kind == 3 ? 1 : kind == 4 ? 2 : kind == 6 ? 4 : 0;
    }

    private static function validateColorDepth(kind:int, depth:int):void {
      if (kind == 0 || kind == 4) {
        if (depth != 1 && depth != 2 && depth != 4 && depth != 8 && depth != 16) {
          throw new Error("unsupported PNG: " + depth + " bits per channel with color type " + kind);
        }
      } else if (kind == 2 || kind == 6) {
        if (depth != 8 && depth != 16) {
          throw new Error("unsupported PNG: " + depth + " bits per channel with color type " + kind);
        }
      } else if (kind == 3) {
        if (depth != 1 && depth != 2 && depth != 4 && depth != 8) {
          throw new Error("unsupported PNG: " + depth + " bits per channel with color type " + kind);
        }
      }
    }

    private static function getAdam7Passes():Vector.<Object> {
      var passes:Vector.<Object> = new Vector.<Object>();
      passes.push({ x0: 0, y0: 0, dx: 8, dy: 8 });
      passes.push({ x0: 4, y0: 0, dx: 8, dy: 8 });
      passes.push({ x0: 0, y0: 4, dx: 4, dy: 8 });
      passes.push({ x0: 2, y0: 0, dx: 4, dy: 4 });
      passes.push({ x0: 0, y0: 2, dx: 2, dy: 4 });
      passes.push({ x0: 1, y0: 0, dx: 2, dy: 2 });
      passes.push({ x0: 0, y0: 1, dx: 1, dy: 2 });
      return passes;
    }

    private static function convertRaw(raw:int, stride:int, w:int, h:int, depth:int, kind:int, palette:ByteArray, trns:ByteArray, out:int):void {
      if (depth < 8) {
        convertRawPacked(raw, stride, w, h, depth, kind, palette, trns, out);
      } else if (depth == 8) {
        convertRaw8(raw, stride, w, h, kind, palette, trns, out);
      } else if (depth == 16) {
        convertRaw16(raw, stride, w, h, kind, trns, out);
      }
    }

    private static function convertRawPacked(raw:int, stride:int, w:int, h:int, depth:int, kind:int, palette:ByteArray, trns:ByteArray, out:int):void {
      var pixelsPerByte:int = 8 / depth;
      var mask:int = (1 << depth) - 1;
      var y:int = 0;
      while (y < h) {
        var row:int = raw + y * (stride + 1) + 1;
        var dst:int = out + y * w * 4;
        var x:int = 0;
        while (x < w) {
          var bytePos:int = x / pixelsPerByte;
          var bitPos:int = depth * (pixelsPerByte - 1 - (x % pixelsPerByte));
          var byte:int = mem_load_u8(row + bytePos);
          var value:int = (byte >> bitPos) & mask;
          var r:int = 0;
          var g:int = 0;
          var b:int = 0;
          var a:int = 255;
          if (kind == 0) {
            var scaled:int = scaleTo8Bit(value, depth);
            r = scaled;
            g = scaled;
            b = scaled;
            if (trns != null && trns.length >= 2) {
              var trnsVal:int = mem_load_u8(trns.pointer) * 256 + mem_load_u8(trns.pointer + 1);
              if (value == trnsVal) { a = 0; }
            }
          } else if (kind == 3) {
            if (value * 3 + 2 >= palette.length) { throw new Error("PNG palette index out of range"); }
            r = mem_load_u8(palette.pointer + value * 3);
            g = mem_load_u8(palette.pointer + value * 3 + 1);
            b = mem_load_u8(palette.pointer + value * 3 + 2);
            a = trns != null && value < trns.length ? mem_load_u8(trns.pointer + value) : 255;
          }
          var d:int = dst + x * 4;
          mem_store_u8(d, r);
          mem_store_u8(d + 1, g);
          mem_store_u8(d + 2, b);
          mem_store_u8(d + 3, a);
          x += 1;
        }
        y += 1;
      }
    }

    private static function convertRaw8(raw:int, stride:int, w:int, h:int, kind:int, palette:ByteArray, trns:ByteArray, out:int):void {
      var y:int = 0;
      while (y < h) {
        var row:int = raw + y * (stride + 1) + 1;
        var dst:int = out + y * w * 4;
        var x:int = 0;
        while (x < w) {
          var p:int = row + x * getChannels(kind);
          var d:int = dst + x * 4;
          var r:int = 0;
          var g:int = 0;
          var b:int = 0;
          var a:int = 255;
          if (kind == 6) {
            r = mem_load_u8(p);
            g = mem_load_u8(p + 1);
            b = mem_load_u8(p + 2);
            a = mem_load_u8(p + 3);
          } else if (kind == 2) {
            r = mem_load_u8(p);
            g = mem_load_u8(p + 1);
            b = mem_load_u8(p + 2);
            if (trns != null && trns.length >= 6) {
              if (r == mem_load_u8(trns.pointer + 1) && g == mem_load_u8(trns.pointer + 3) && b == mem_load_u8(trns.pointer + 5)) { a = 0; }
            }
          } else if (kind == 0) {
            var v:int = mem_load_u8(p);
            r = v;
            g = v;
            b = v;
            if (trns != null && trns.length >= 2) {
              var trnsVal:int = mem_load_u8(trns.pointer) * 256 + mem_load_u8(trns.pointer + 1);
              if (v == trnsVal) { a = 0; }
            }
          } else if (kind == 4) {
            v = mem_load_u8(p);
            r = v;
            g = v;
            b = v;
            a = mem_load_u8(p + 1);
          } else if (kind == 3) {
            var index:int = mem_load_u8(p);
            if (index * 3 + 2 >= palette.length) { throw new Error("PNG palette index out of range"); }
            r = mem_load_u8(palette.pointer + index * 3);
            g = mem_load_u8(palette.pointer + index * 3 + 1);
            b = mem_load_u8(palette.pointer + index * 3 + 2);
            a = trns != null && index < trns.length ? mem_load_u8(trns.pointer + index) : 255;
          }
          mem_store_u8(d, r);
          mem_store_u8(d + 1, g);
          mem_store_u8(d + 2, b);
          mem_store_u8(d + 3, a);
          x += 1;
        }
        y += 1;
      }
    }

    private static function convertRaw16(raw:int, stride:int, w:int, h:int, kind:int, trns:ByteArray, out:int):void {
      var y:int = 0;
      while (y < h) {
        var row:int = raw + y * (stride + 1) + 1;
        var dst:int = out + y * w * 4;
        var x:int = 0;
        while (x < w) {
          var offset:int = x * getChannels(kind) * 2;
          var d:int = dst + x * 4;
          var r:int = 0;
          var g:int = 0;
          var b:int = 0;
          var a:int = 255;
          if (kind == 6) {
            r = mem_load_u8(row + offset);
            g = mem_load_u8(row + offset + 2);
            b = mem_load_u8(row + offset + 4);
            a = mem_load_u8(row + offset + 6);
          } else if (kind == 2) {
            r = mem_load_u8(row + offset);
            g = mem_load_u8(row + offset + 2);
            b = mem_load_u8(row + offset + 4);
            if (trns != null && trns.length >= 6) {
              var trnsR:int = mem_load_u8(trns.pointer) * 256 + mem_load_u8(trns.pointer + 1);
              var trnsG:int = mem_load_u8(trns.pointer + 2) * 256 + mem_load_u8(trns.pointer + 3);
              var trnsB:int = mem_load_u8(trns.pointer + 4) * 256 + mem_load_u8(trns.pointer + 5);
              var pixelR:int = mem_load_u8(row + offset) * 256 + mem_load_u8(row + offset + 1);
              var pixelG:int = mem_load_u8(row + offset + 2) * 256 + mem_load_u8(row + offset + 3);
              var pixelB:int = mem_load_u8(row + offset + 4) * 256 + mem_load_u8(row + offset + 5);
              if (pixelR == trnsR && pixelG == trnsG && pixelB == trnsB) { a = 0; }
            }
          } else if (kind == 0) {
            var v16:int = mem_load_u8(row + offset) * 256 + mem_load_u8(row + offset + 1);
            var scaled:int = v16 >> 8;
            r = scaled;
            g = scaled;
            b = scaled;
            if (trns != null && trns.length >= 2) {
              var trnsVal16:int = mem_load_u8(trns.pointer) * 256 + mem_load_u8(trns.pointer + 1);
              if (v16 == trnsVal16) { a = 0; }
            }
          } else if (kind == 4) {
            v16 = mem_load_u8(row + offset) * 256 + mem_load_u8(row + offset + 1);
            scaled = v16 >> 8;
            r = scaled;
            g = scaled;
            b = scaled;
            a = mem_load_u8(row + offset + 2);
          }
          mem_store_u8(d, r);
          mem_store_u8(d + 1, g);
          mem_store_u8(d + 2, b);
          mem_store_u8(d + 3, a);
          x += 1;
        }
        y += 1;
      }
    }

    private static function scaleTo8Bit(value:int, depth:int):int {
      if (depth == 8) { return value; }
      var max:int = (1 << depth) - 1;
      return (value * 255) / max;
    }

    private static function scatterPassPixels(raw:int, stride:int, pw:int, ph:int, x0:int, y0:int, dx:int, dy:int, w:int, depth:int, kind:int, palette:ByteArray, trns:ByteArray, out:int):void {
      if (depth < 8) {
        scatterPassPixelsPacked(raw, stride, pw, ph, x0, y0, dx, dy, w, depth, kind, palette, trns, out);
      } else if (depth == 8) {
        scatterPassPixels8(raw, stride, pw, ph, x0, y0, dx, dy, w, kind, palette, trns, out);
      } else if (depth == 16) {
        scatterPassPixels16(raw, stride, pw, ph, x0, y0, dx, dy, w, kind, trns, out);
      }
    }

    private static function scatterPassPixelsPacked(raw:int, stride:int, pw:int, ph:int, x0:int, y0:int, dx:int, dy:int, w:int, depth:int, kind:int, palette:ByteArray, trns:ByteArray, out:int):void {
      var pixelsPerByte:int = 8 / depth;
      var mask:int = (1 << depth) - 1;
      var py:int = 0;
      while (py < ph) {
        var row:int = raw + py * (stride + 1) + 1;
        var px:int = 0;
        while (px < pw) {
          var bytePos:int = px / pixelsPerByte;
          var bitPos:int = depth * (pixelsPerByte - 1 - (px % pixelsPerByte));
          var byte:int = mem_load_u8(row + bytePos);
          var value:int = (byte >> bitPos) & mask;
          var r:int = 0;
          var g:int = 0;
          var b:int = 0;
          var a:int = 255;
          if (kind == 0) {
            var scaled:int = scaleTo8Bit(value, depth);
            r = scaled;
            g = scaled;
            b = scaled;
            if (trns != null && trns.length >= 2) {
              var trnsVal:int = mem_load_u8(trns.pointer) * 256 + mem_load_u8(trns.pointer + 1);
              if (value == trnsVal) { a = 0; }
            }
          } else if (kind == 3) {
            if (value * 3 + 2 >= palette.length) { throw new Error("PNG palette index out of range"); }
            r = mem_load_u8(palette.pointer + value * 3);
            g = mem_load_u8(palette.pointer + value * 3 + 1);
            b = mem_load_u8(palette.pointer + value * 3 + 2);
            a = trns != null && value < trns.length ? mem_load_u8(trns.pointer + value) : 255;
          }
          var imageX:int = x0 + px * dx;
          var imageY:int = y0 + py * dy;
          if (imageX < w) {
            var d:int = out + (imageY * w + imageX) * 4;
            mem_store_u8(d, r);
            mem_store_u8(d + 1, g);
            mem_store_u8(d + 2, b);
            mem_store_u8(d + 3, a);
          }
          px += 1;
        }
        py += 1;
      }
    }

    private static function scatterPassPixels8(raw:int, stride:int, pw:int, ph:int, x0:int, y0:int, dx:int, dy:int, w:int, kind:int, palette:ByteArray, trns:ByteArray, out:int):void {
      var channels:int = getChannels(kind);
      var py:int = 0;
      while (py < ph) {
        var row:int = raw + py * (stride + 1) + 1;
        var px:int = 0;
        while (px < pw) {
          var p:int = row + px * channels;
          var r:int = 0;
          var g:int = 0;
          var b:int = 0;
          var a:int = 255;
          if (kind == 6) {
            r = mem_load_u8(p);
            g = mem_load_u8(p + 1);
            b = mem_load_u8(p + 2);
            a = mem_load_u8(p + 3);
          } else if (kind == 2) {
            r = mem_load_u8(p);
            g = mem_load_u8(p + 1);
            b = mem_load_u8(p + 2);
            if (trns != null && trns.length >= 6) {
              if (r == mem_load_u8(trns.pointer + 1) && g == mem_load_u8(trns.pointer + 3) && b == mem_load_u8(trns.pointer + 5)) { a = 0; }
            }
          } else if (kind == 0) {
            var v:int = mem_load_u8(p);
            r = v;
            g = v;
            b = v;
            if (trns != null && trns.length >= 2) {
              var trnsVal:int = mem_load_u8(trns.pointer) * 256 + mem_load_u8(trns.pointer + 1);
              if (v == trnsVal) { a = 0; }
            }
          } else if (kind == 4) {
            v = mem_load_u8(p);
            r = v;
            g = v;
            b = v;
            a = mem_load_u8(p + 1);
          } else if (kind == 3) {
            var index:int = mem_load_u8(p);
            if (index * 3 + 2 >= palette.length) { throw new Error("PNG palette index out of range"); }
            r = mem_load_u8(palette.pointer + index * 3);
            g = mem_load_u8(palette.pointer + index * 3 + 1);
            b = mem_load_u8(palette.pointer + index * 3 + 2);
            a = trns != null && index < trns.length ? mem_load_u8(trns.pointer + index) : 255;
          }
          var imageX:int = x0 + px * dx;
          var imageY:int = y0 + py * dy;
          if (imageX < w) {
            var d:int = out + (imageY * w + imageX) * 4;
            mem_store_u8(d, r);
            mem_store_u8(d + 1, g);
            mem_store_u8(d + 2, b);
            mem_store_u8(d + 3, a);
          }
          px += 1;
        }
        py += 1;
      }
    }

    private static function scatterPassPixels16(raw:int, stride:int, pw:int, ph:int, x0:int, y0:int, dx:int, dy:int, w:int, kind:int, trns:ByteArray, out:int):void {
      var channels:int = getChannels(kind);
      var py:int = 0;
      while (py < ph) {
        var row:int = raw + py * (stride + 1) + 1;
        var px:int = 0;
        while (px < pw) {
          var offset:int = px * channels * 2;
          var r:int = 0;
          var g:int = 0;
          var b:int = 0;
          var a:int = 255;
          if (kind == 6) {
            r = mem_load_u8(row + offset);
            g = mem_load_u8(row + offset + 2);
            b = mem_load_u8(row + offset + 4);
            a = mem_load_u8(row + offset + 6);
          } else if (kind == 2) {
            r = mem_load_u8(row + offset);
            g = mem_load_u8(row + offset + 2);
            b = mem_load_u8(row + offset + 4);
            if (trns != null && trns.length >= 6) {
              var trnsR:int = mem_load_u8(trns.pointer) * 256 + mem_load_u8(trns.pointer + 1);
              var trnsG:int = mem_load_u8(trns.pointer + 2) * 256 + mem_load_u8(trns.pointer + 3);
              var trnsB:int = mem_load_u8(trns.pointer + 4) * 256 + mem_load_u8(trns.pointer + 5);
              var pixelR:int = mem_load_u8(row + offset) * 256 + mem_load_u8(row + offset + 1);
              var pixelG:int = mem_load_u8(row + offset + 2) * 256 + mem_load_u8(row + offset + 3);
              var pixelB:int = mem_load_u8(row + offset + 4) * 256 + mem_load_u8(row + offset + 5);
              if (pixelR == trnsR && pixelG == trnsG && pixelB == trnsB) { a = 0; }
            }
          } else if (kind == 0) {
            var v16:int = mem_load_u8(row + offset) * 256 + mem_load_u8(row + offset + 1);
            var scaled:int = v16 >> 8;
            r = scaled;
            g = scaled;
            b = scaled;
            if (trns != null && trns.length >= 2) {
              var trnsVal16:int = mem_load_u8(trns.pointer) * 256 + mem_load_u8(trns.pointer + 1);
              if (v16 == trnsVal16) { a = 0; }
            }
          } else if (kind == 4) {
            v16 = mem_load_u8(row + offset) * 256 + mem_load_u8(row + offset + 1);
            scaled = v16 >> 8;
            r = scaled;
            g = scaled;
            b = scaled;
            a = mem_load_u8(row + offset + 2);
          }
          var imageX:int = x0 + px * dx;
          var imageY:int = y0 + py * dy;
          if (imageX < w) {
            var d:int = out + (imageY * w + imageX) * 4;
            mem_store_u8(d, r);
            mem_store_u8(d + 1, g);
            mem_store_u8(d + 2, b);
            mem_store_u8(d + 3, a);
          }
          px += 1;
        }
        py += 1;
      }
    }

    public static function encode(image:Image):ByteArray {
      initCrc32Table();
      var png:ByteArray = new ByteArray();
      writePngSignature(png);
      writeIhdr(png, image.width, image.height);
      writeIdat(png, image);
      writeIend(png);
      return png;
    }

    private static function initCrc32Table():void {
      if (crc32_table != null) { return; }
      crc32_table = new Vector.<int>();
      var i:int = 0;
      while (i < 256) {
        var c:int = i;
        var k:int = 0;
        while (k < 8) {
          if ((c & 1) != 0) {
            c = 0xedb88320 ^ (c >>> 1);
          } else {
            c = c >>> 1;
          }
          k += 1;
        }
        crc32_table.push(c);
        i += 1;
      }
    }

    private static function crc32(data:ByteArray, offset:int, len:int):int {
      initCrc32Table();
      var crc:int = 0xffffffff;
      var i:int = 0;
      while (i < len) {
        var byte:int = mem_load_u8(data.pointer + offset + i) & 0xff;
        crc = crc32_table[(crc ^ byte) & 0xff] ^ (crc >>> 8);
        i += 1;
      }
      return crc ^ 0xffffffff;
    }

    private static function writePngSignature(png:ByteArray):void {
      png.length = 8;
      mem_store_u8(png.pointer + 0, 137);
      mem_store_u8(png.pointer + 1, 80);
      mem_store_u8(png.pointer + 2, 78);
      mem_store_u8(png.pointer + 3, 71);
      mem_store_u8(png.pointer + 4, 13);
      mem_store_u8(png.pointer + 5, 10);
      mem_store_u8(png.pointer + 6, 26);
      mem_store_u8(png.pointer + 7, 10);
    }

    private static function writeIhdr(png:ByteArray, w:int, h:int):void {
      var chunk:ByteArray = new ByteArray();
      writeU32(chunk, w);
      writeU32(chunk, h);
      chunk.length += 5;
      mem_store_u8(chunk.pointer + 8, 8);
      mem_store_u8(chunk.pointer + 9, 6);
      writeChunk(png, "IHDR", chunk);
      chunk.dispose();
    }

    private static function writeIdat(png:ByteArray, image:Image):void {
      var w:int = image.width;
      var h:int = image.height;
      var data:ByteArray = new ByteArray();
      data.length = h * (w * 4 + 1);
      var y:int = 0;
      while (y < h) {
        var dst:int = data.pointer + y * (w * 4 + 1);
        mem_store_u8(dst, 0);
        mem_copy(dst + 1, image.data.pointer + y * w * 4, w * 4);
        y += 1;
      }
      data.compress();
      writeChunk(png, "IDAT", data);
      data.dispose();
    }

    private static function writeIend(png:ByteArray):void {
      var chunk:ByteArray = new ByteArray();
      writeChunk(png, "IEND", chunk);
      chunk.dispose();
    }

    private static function writeChunk(png:ByteArray, type:String, data:ByteArray):void {
      var typePos:int = png.length + 4;
      writeU32(png, data.length);
      var at:int = png.length;
      png.length = at + 4 + data.length;
      mem_store_u8(png.pointer + at, type.charCodeAt(0));
      mem_store_u8(png.pointer + at + 1, type.charCodeAt(1));
      mem_store_u8(png.pointer + at + 2, type.charCodeAt(2));
      mem_store_u8(png.pointer + at + 3, type.charCodeAt(3));
      mem_copy(png.pointer + at + 4, data.pointer, data.length);
      writeU32(png, crc32(png, typePos, 4 + data.length));
    }

    private static function writeU32(buf:ByteArray, value:int):void {
      var at:int = buf.length;
      buf.length = at + 4;
      mem_store_u8(buf.pointer + at, (value >> 24) & 0xff);
      mem_store_u8(buf.pointer + at + 1, (value >> 16) & 0xff);
      mem_store_u8(buf.pointer + at + 2, (value >> 8) & 0xff);
      mem_store_u8(buf.pointer + at + 3, value & 0xff);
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
