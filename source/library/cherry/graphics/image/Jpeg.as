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
  /** Reads JPEG pictures. */
  public class Jpeg {
    private static var zigzag:Vector.<int> = new <int>[
       0,  1,  8, 16,  9,  2,  3, 10, 17, 24, 32, 25, 18, 11,  4,  5,
      12, 19, 26, 33, 40, 48, 41, 34, 27, 20, 13,  6,  7, 14, 21, 28,
      35, 42, 49, 56, 57, 50, 43, 36, 29, 22, 15, 23, 30, 37, 44, 51,
      58, 59, 52, 45, 38, 31, 39, 46, 53, 60, 61, 54, 47, 55, 62, 63
    ];
    private static var cosines:Vector.<int> = null;

    private var at:int;
    private var end:int;
    private var pos:int;
    private var bits:int;
    private var bitCount:int;

    private var quant:Vector.<int> = new Vector.<int>(256);
    private var fast:Vector.<int> = new Vector.<int>(1024);
    private var maxCode:Vector.<int> = new Vector.<int>(72);
    private var minCode:Vector.<int> = new Vector.<int>(72);
    private var firstVal:Vector.<int> = new Vector.<int>(72);
    private var symbols:Vector.<int> = new Vector.<int>(1024);

    private var width:int;
    private var height:int;
    private var count:int;
    private var ids:Vector.<int> = new Vector.<int>(4);
    private var sampleX:Vector.<int> = new Vector.<int>(4);
    private var sampleY:Vector.<int> = new Vector.<int>(4);
    private var quantOf:Vector.<int> = new Vector.<int>(4);
    private var dcTable:Vector.<int> = new Vector.<int>(4);
    private var acTable:Vector.<int> = new Vector.<int>(4);
    private var planes:Vector.<ByteArray> = new Vector.<ByteArray>(4);
    private var strides:Vector.<int> = new Vector.<int>(4);
    private var maxX:int;
    private var maxY:int;
    private var restart:int;
    private var transform:int = -1;
    private var coef:Vector.<int> = new Vector.<int>(64);
    private var temp:Vector.<int> = new Vector.<int>(64);

    /**
     * Decodes a baseline or extended sequential JPEG: Huffman coded, 8 bits, gray or YCbCr, any chroma subsampling,
     * restart intervals. Chroma is upsampled like libjpeg does (triangle filter for 2x, replication otherwise). Throws an Error that says what is wrong or unsupported.
     */
    public static function decode(src:ByteArray):Image {
      var jpeg:Jpeg = new Jpeg();
      jpeg.at = src.pointer;
      jpeg.end = src.pointer + src.length;
      return jpeg.run();
    }

    private function run():Image {
      if (end - at < 4 || __memLoadU8(at) != 255 || __memLoadU8(at + 1) != 216) { throw new Error("not a JPEG file"); }
      initCosines();
      pos = at + 2;
      var scans:int = 0;
      while (true) {
        if (pos + 2 > end) { throw new Error("JPEG data is truncated"); }
        if (__memLoadU8(pos) != 255) { throw new Error("JPEG marker expected"); }
        var marker:int = __memLoadU8(pos + 1);
        pos += 2;
        if (marker == 255) { pos -= 1; continue; }
        if (marker == 216 || marker == 1 || marker == 0 || (marker >= 208 && marker <= 215)) { continue; }
        if (marker == 217) { break; }
        if (pos + 2 > end) { throw new Error("JPEG data is truncated"); }
        var len:int = (__memLoadU8(pos) << 8) | __memLoadU8(pos + 1);
        if (len < 2 || pos + len > end) { throw new Error("JPEG data is truncated"); }
        var body:int = pos + 2;
        var stop:int = pos + len;
        pos = stop;
        if (marker == 219) { readQuant(body, stop); }
        else if (marker == 196) { readHuffman(body, stop); }
        else if (marker == 192 || marker == 193) { readFrame(body, stop); }
        else if (marker == 194) { throw new Error("progressive JPEG is not supported"); }
        else if (marker >= 195 && marker <= 207 && marker != 200 && marker != 204) { throw new Error("unsupported JPEG type"); }
        else if (marker == 221 && len >= 4) { restart = (__memLoadU8(body) << 8) | __memLoadU8(body + 1); }
        else if (marker == 238 && len >= 14 && __memLoadU8(body) == 65 && __memLoadU8(body + 1) == 100) { transform = __memLoadU8(body + 11); }
        else if (marker == 218) {
          if (count == 0) { throw new Error("JPEG scan before frame"); }
          readScan(body, stop);
          scans += 1;
        }
      }
      if (scans == 0) { throw new Error("JPEG has no image data"); }
      return output();
    }

    private static function initCosines():void {
      if (cosines != null) { return; }
      cosines = new Vector.<int>(64);
      var x:int = 0;
      while (x < 8) {
        var u:int = 0;
        while (u < 8) {
          var c:Number = u == 0 ? 0.7071067811865476 : 1.0;
          cosines[x * 8 + u] = int(Math.round(c * 0.5 * Math.cos((2 * x + 1) * u * Math.PI / 16) * 4096));
          u += 1;
        }
        x += 1;
      }
    }

    private function readQuant(p:int, stop:int):void {
      while (p < stop) {
        var info:int = __memLoadU8(p);
        var id:int = info & 15;
        var wide:Boolean = (info >> 4) != 0;
        p += 1;
        if (id > 3 || p + (wide ? 128 : 64) > stop) { throw new Error("JPEG quantization table is invalid"); }
        var i:int = 0;
        while (i < 64) {
          quant[id * 64 + zigzag[i]] = wide ? (__memLoadU8(p + i * 2) << 8) | __memLoadU8(p + i * 2 + 1) : __memLoadU8(p + i);
          i += 1;
        }
        p += wide ? 128 : 64;
      }
    }

    private function readHuffman(p:int, stop:int):void {
      while (p < stop) {
        var info:int = __memLoadU8(p);
        var t:int = ((info >> 4) << 1) | (info & 15);
        if ((info & 15) > 1 || (info >> 4) > 1 || p + 17 > stop) { throw new Error("JPEG Huffman table is invalid"); }
        var total:int = 0;
        var len:int = 1;
        while (len <= 16) {
          total += __memLoadU8(p + len);
          len += 1;
        }
        if (total > 256 || p + 17 + total > stop) { throw new Error("JPEG Huffman table is invalid"); }
        var i:int = 0;
        while (i < total) {
          symbols[t * 256 + i] = __memLoadU8(p + 17 + i);
          i += 1;
        }
        i = 0;
        while (i < 256) {
          fast[t * 256 + i] = 0;
          i += 1;
        }
        var code:int = 0;
        var k:int = 0;
        len = 1;
        while (len <= 16) {
          var n:int = __memLoadU8(p + len);
          if (code + n > (1 << len)) { throw new Error("JPEG Huffman table is invalid"); }
          firstVal[t * 18 + len] = k;
          minCode[t * 18 + len] = code;
          var j:int = 0;
          while (j < n && len <= 8) {
            var lo:int = (code + j) << (8 - len);
            var hi:int = lo + (1 << (8 - len));
            while (lo < hi) {
              fast[t * 256 + lo] = (len << 8) | symbols[t * 256 + k + j];
              lo += 1;
            }
            j += 1;
          }
          code += n;
          k += n;
          maxCode[t * 18 + len] = n == 0 ? -1 : code - 1;
          code = code << 1;
          len += 1;
        }
        p += 17 + total;
      }
    }

    private function readFrame(p:int, stop:int):void {
      if (count != 0) { throw new Error("JPEG has more than one frame"); }
      if (stop - p < 6) { throw new Error("JPEG frame header is truncated"); }
      if (__memLoadU8(p) != 8) { throw new Error("unsupported JPEG sample precision " + __memLoadU8(p)); }
      height = (__memLoadU8(p + 1) << 8) | __memLoadU8(p + 2);
      width = (__memLoadU8(p + 3) << 8) | __memLoadU8(p + 4);
      var n:int = __memLoadU8(p + 5);
      if (width < 1 || height < 1 || width > 20000 || height > 20000) { throw new Error("JPEG image size is invalid"); }
      if (n != 1 && n != 3) { throw new Error("unsupported JPEG component count " + n); }
      if (stop - p < 6 + n * 3) { throw new Error("JPEG frame header is truncated"); }
      maxX = 1;
      maxY = 1;
      var i:int = 0;
      while (i < n) {
        ids[i] = __memLoadU8(p + 6 + i * 3);
        sampleX[i] = __memLoadU8(p + 7 + i * 3) >> 4;
        sampleY[i] = __memLoadU8(p + 7 + i * 3) & 15;
        quantOf[i] = __memLoadU8(p + 8 + i * 3);
        if (sampleX[i] < 1 || sampleX[i] > 4 || sampleY[i] < 1 || sampleY[i] > 4 || quantOf[i] > 3) { throw new Error("JPEG frame header is invalid"); }
        maxX = Math.max(maxX, sampleX[i]);
        maxY = Math.max(maxY, sampleY[i]);
        i += 1;
      }
      count = n;
      var mcusX:int = (width + maxX * 8 - 1) / (maxX * 8);
      var mcusY:int = (height + maxY * 8 - 1) / (maxY * 8);
      i = 0;
      while (i < n) {
        strides[i] = mcusX * sampleX[i] * 8;
        planes[i] = new ByteArray();
        planes[i].length = strides[i] * mcusY * sampleY[i] * 8;
        i += 1;
      }
    }

    private function readScan(p:int, stop:int):void {
      var n:int = __memLoadU8(p);
      if (n < 1 || n > count || stop - p < 4 + n * 2) { throw new Error("JPEG scan header is invalid"); }
      var scanComp:Vector.<int> = new Vector.<int>(n);
      var i:int = 0;
      while (i < n) {
        var id:int = __memLoadU8(p + 1 + i * 2);
        var c:int = 0;
        while (c < count && ids[c] != id) { c += 1; }
        if (c == count) { throw new Error("JPEG scan names an unknown component"); }
        scanComp[i] = c;
        dcTable[c] = __memLoadU8(p + 2 + i * 2) >> 4;
        acTable[c] = 2 + (__memLoadU8(p + 2 + i * 2) & 15);
        if (dcTable[c] > 1 || acTable[c] > 3) { throw new Error("JPEG scan table is invalid"); }
        i += 1;
      }
      if (__memLoadU8(p + 1 + n * 2) != 0 || __memLoadU8(p + 2 + n * 2) != 63) { throw new Error("progressive JPEG is not supported"); }
      bits = 0;
      bitCount = 0;
      var preds:Vector.<int> = new Vector.<int>(4);
      var untilRestart:int = restart;
      var cols:int = (width + maxX * 8 - 1) / (maxX * 8);
      var rows:int = (height + maxY * 8 - 1) / (maxY * 8);
      var only:int = scanComp[0];
      if (n == 1) {
        cols = (((width * sampleX[only] + maxX - 1) / maxX) + 7) >> 3;
        rows = (((height * sampleY[only] + maxY - 1) / maxY) + 7) >> 3;
      }
      var row:int = 0;
      while (row < rows) {
        var col:int = 0;
        while (col < cols) {
          if (restart != 0 && untilRestart == 0) {
            skipRestart();
            preds[0] = 0;
            preds[1] = 0;
            preds[2] = 0;
            preds[3] = 0;
            untilRestart = restart;
          }
          if (n == 1) {
            preds[only] = block(only, col, row, preds[only]);
          } else {
            var s:int = 0;
            while (s < n) {
              var comp:int = scanComp[s];
              var by:int = 0;
              while (by < sampleY[comp]) {
                var bx:int = 0;
                while (bx < sampleX[comp]) {
                  preds[comp] = block(comp, col * sampleX[comp] + bx, row * sampleY[comp] + by, preds[comp]);
                  bx += 1;
                }
                by += 1;
              }
              s += 1;
            }
          }
          untilRestart -= 1;
          col += 1;
        }
        row += 1;
      }
      while (pos + 1 < end && !(__memLoadU8(pos) == 255 && __memLoadU8(pos + 1) != 0 && __memLoadU8(pos + 1) != 255 && (__memLoadU8(pos + 1) < 208 || __memLoadU8(pos + 1) > 215))) { pos += 1; }
    }

    private function skipRestart():void {
      bits = 0;
      bitCount = 0;
      while (pos + 1 < end) {
        var m:int = __memLoadU8(pos + 1);
        if (__memLoadU8(pos) == 255 && m >= 208 && m <= 215) {
          pos += 2;
          return;
        }
        if (__memLoadU8(pos) == 255 && m != 0 && m != 255) { return; }
        pos += 1;
      }
    }

    private function fill():void {
      while (bitCount <= 24) {
        var b:int = 0;
        if (pos < end) {
          b = __memLoadU8(pos);
          if (b == 255) {
            var next:int = pos + 1 < end ? __memLoadU8(pos + 1) : 217;
            if (next == 0) { pos += 2; }
            else { b = 0; }
          } else {
            pos += 1;
          }
        }
        bits = (bits << 8) | b;
        bitCount += 8;
      }
    }

    private function getBits(n:int):int {
      if (bitCount < n) { fill(); }
      bitCount -= n;
      return (bits >> bitCount) & ((1 << n) - 1);
    }

    private function symbol(t:int):int {
      if (bitCount < 16) { fill(); }
      var e:int = fast[t * 256 + ((bits >> (bitCount - 8)) & 255)];
      if (e != 0) {
        bitCount -= e >> 8;
        return e & 255;
      }
      var code:int = 0;
      var len:int = 1;
      while (len <= 16) {
        code = (code << 1) | getBits(1);
        var top:int = maxCode[t * 18 + len];
        if (top >= 0 && code <= top) { return symbols[t * 256 + firstVal[t * 18 + len] + code - minCode[t * 18 + len]]; }
        len += 1;
      }
      throw new Error("JPEG Huffman code is invalid");
    }

    private function extend(s:int):int {
      if (s == 0) { return 0; }
      var v:int = getBits(s);
      return v < (1 << (s - 1)) ? v - (1 << s) + 1 : v;
    }

    private function block(comp:int, bx:int, by:int, pred:int):int {
      var q:int = quantOf[comp] * 64;
      var i:int = 0;
      while (i < 64) {
        coef[i] = 0;
        i += 1;
      }
      pred += extend(symbol(dcTable[comp]));
      coef[0] = pred * quant[q];
      var last:int = 0;
      var k:int = 1;
      var t:int = acTable[comp];
      while (k < 64) {
        var rs:int = symbol(t);
        var s:int = rs & 15;
        var r:int = rs >> 4;
        if (s == 0) {
          if (r != 15) { break; }
          k += 16;
          continue;
        }
        k += r;
        if (k > 63) { throw new Error("JPEG block is invalid"); }
        var z:int = zigzag[k];
        coef[z] = extend(s) * quant[q + z];
        last = k;
        k += 1;
      }
      store(comp, bx, by, last);
      return pred;
    }

    private function store(comp:int, bx:int, by:int, last:int):void {
      var stride:int = strides[comp];
      var dst:int = planes[comp].pointer + by * 8 * stride + bx * 8;
      var x:int;
      var y:int;
      if (last == 0) {
        var flat:int = ((coef[0] + 4) >> 3) + 128;
        flat = flat < 0 ? 0 : flat > 255 ? 255 : flat;
        y = 0;
        while (y < 8) {
          x = 0;
          while (x < 8) {
            __memStoreU8(dst + y * stride + x, flat);
            x += 1;
          }
          y += 1;
        }
        return;
      }
      y = 0;
      while (y < 8) {
        x = 0;
        while (x < 8) {
          var sum:int = 0;
          var u:int = 0;
          while (u < 8) {
            sum += cosines[x * 8 + u] * coef[y * 8 + u];
            u += 1;
          }
          temp[y * 8 + x] = (sum + 128) >> 8;
          x += 1;
        }
        y += 1;
      }
      x = 0;
      while (x < 8) {
        y = 0;
        while (y < 8) {
          var acc:int = 0;
          var v:int = 0;
          while (v < 8) {
            acc += cosines[y * 8 + v] * temp[v * 8 + x];
            v += 1;
          }
          var value:int = ((acc + 32768) >> 16) + 128;
          __memStoreU8(dst + y * stride + x, value < 0 ? 0 : value > 255 ? 255 : value);
          y += 1;
        }
        x += 1;
      }
    }

    private function expand(c:int):void {
      var rx:int = maxX / sampleX[c];
      var ry:int = maxY / sampleY[c];
      if ((rx == 1 && ry == 1) || rx > 2 || ry > 2 || rx * sampleX[c] != maxX || ry * sampleY[c] != maxY) { return; }
      var cw:int = (width * sampleX[c] + maxX - 1) / maxX;
      var ch:int = (height * sampleY[c] + maxY - 1) / maxY;
      var src:int = planes[c].pointer;
      var stride:int = strides[c];
      var wide:int = cw * rx;
      var big:ByteArray = new ByteArray();
      big.length = wide * ch * ry;
      var dst:int = big.pointer;
      var col:Vector.<int> = new Vector.<int>(cw);
      var oy:int = 0;
      while (oy < ch * ry) {
        var near:int = oy / ry;
        var far:int = (oy & 1) == 0 ? Math.max(near - 1, 0) : Math.min(near + 1, ch - 1);
        var i:int = 0;
        while (i < cw) {
          col[i] = ry == 2 ? 3 * __memLoadU8(src + near * stride + i) + __memLoadU8(src + far * stride + i) : 4 * __memLoadU8(src + near * stride + i);
          i += 1;
        }
        var row:int = dst + oy * wide;
        var odd:int = oy & 1;
        i = 0;
        while (i < cw) {
          if (rx == 1) {
            __memStoreU8(row + i, (col[i] + (ry == 2 ? 1 + odd : 0)) >> 2);
          } else {
            var left:int = i > 0 ? col[i - 1] : col[i];
            var right:int = i < cw - 1 ? col[i + 1] : col[i];
            __memStoreU8(row + i * 2, (3 * col[i] + left + (ry == 2 ? 8 : 4)) >> 4);
            __memStoreU8(row + i * 2 + 1, (3 * col[i] + right + (ry == 2 ? 7 : 8)) >> 4);
          }
          i += 1;
        }
        oy += 1;
      }
      planes[c].dispose();
      planes[c] = big;
      strides[c] = wide;
      sampleX[c] = maxX;
      sampleY[c] = maxY;
    }

    private function output():Image {
      var image:Image = new Image(width, height);
      var out:int = image.data.pointer;
      var e:int = 1;
      while (e < count) {
        expand(e);
        e += 1;
      }
      var xs:Vector.<int> = new Vector.<int>(width * 3);
      var c:int = 0;
      while (c < count) {
        var x:int = 0;
        while (x < width) {
          xs[c * width + x] = x * sampleX[c] / maxX;
          x += 1;
        }
        c += 1;
      }
      var y:int = 0;
      while (y < height) {
        var row0:int = planes[0].pointer + int(y * sampleY[0] / maxY) * strides[0];
        var row1:int = count == 3 ? planes[1].pointer + int(y * sampleY[1] / maxY) * strides[1] : 0;
        var row2:int = count == 3 ? planes[2].pointer + int(y * sampleY[2] / maxY) * strides[2] : 0;
        var rgb:Boolean = transform == 0;
        x = 0;
        while (x < width) {
          var d:int = out + (y * width + x) * 4;
          var l:int = __memLoadU8(row0 + xs[x]);
          if (count == 1) {
            __memStoreU8(d, l);
            __memStoreU8(d + 1, l);
            __memStoreU8(d + 2, l);
          } else {
            var cb:int = __memLoadU8(row1 + xs[width + x]);
            var cr:int = __memLoadU8(row2 + xs[width * 2 + x]);
            var r:int = l;
            var g:int = cb;
            var b:int = cr;
            if (!rgb) {
              cb -= 128;
              cr -= 128;
              r = l + ((91881 * cr + 32768) >> 16);
              g = l - ((22554 * cb + 46802 * cr + 32768) >> 16);
              b = l + ((116130 * cb + 32768) >> 16);
              r = r < 0 ? 0 : r > 255 ? 255 : r;
              g = g < 0 ? 0 : g > 255 ? 255 : g;
              b = b < 0 ? 0 : b > 255 ? 255 : b;
            }
            __memStoreU8(d, r);
            __memStoreU8(d + 1, g);
            __memStoreU8(d + 2, b);
          }
          __memStoreU8(d + 3, 255);
          x += 1;
        }
        y += 1;
      }
      var k:int = 0;
      while (k < count) {
        planes[k].dispose();
        k += 1;
      }
      return image;
    }
  }
}
