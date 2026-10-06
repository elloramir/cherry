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

package {
  /*
   * zlib / deflate for ByteArray.compress() and uncompress(). Reading handles every kind of block;
   * writing emits stored blocks, which any reader accepts (no size reduction).
   */

  internal class Inflater {
    private static var tables:int;

    private var src:int;
    private var srcLen:int;
    private var inPos:int;
    private var bitbuf:int;
    private var bitcnt:int;
    private var out:int;
    private var outCap:int;
    private var outLen:int;
    private var lcount:int;
    private var lsym:int;
    private var dcount:int;
    private var dsym:int;
    private var offs:int;

    public function Inflater(src:int, srcLen:int) {
      this.src = src;
      this.srcLen = srcLen;
      if (tables == 0) { tables = makeTables(); }
      lcount = mem_alloc(16 * 4);
      lsym = mem_alloc(288 * 4);
      dcount = mem_alloc(16 * 4);
      dsym = mem_alloc(30 * 4);
      offs = mem_alloc(16 * 4);
      outCap = srcLen * 4 < 1024 ? 1024 : srcLen * 4;
      out = mem_alloc(outCap);
    }

    private static function makeTables():int {
      var t:int = heapAlloc(4 * (29 + 29 + 30 + 30));
      var lb:Array = [3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258];
      var le:Array = [0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0];
      var db:Array = [1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577];
      var de:Array = [0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13];
      var i:int = 0;
      while (i < 29) { mem_store_i32(t + i * 4, lb[i]); mem_store_i32(t + (29 + i) * 4, le[i]); i += 1; }
      i = 0;
      while (i < 30) { mem_store_i32(t + (58 + i) * 4, db[i]); mem_store_i32(t + (88 + i) * 4, de[i]); i += 1; }
      return t;
    }

    public function dispose():void {
      mem_free(lcount);
      mem_free(lsym);
      mem_free(dcount);
      mem_free(dsym);
      mem_free(offs);
      mem_free(out);
      lcount = 0;
      lsym = 0;
      dcount = 0;
      dsym = 0;
      offs = 0;
      out = 0;
    }

    private function fail(what:String):void {
      throw new IOError("Error #2058: There was an error decompressing the data (" + what + ").", 2058);
    }

    private function bits(need:int):int {
      var val:int = bitbuf;
      while (bitcnt < need) {
        if (inPos >= srcLen) { fail("unexpected end"); }
        val = val | (mem_load_u8(src + inPos) << bitcnt);
        inPos += 1;
        bitcnt += 8;
      }
      bitbuf = val >> need;
      bitcnt -= need;
      return val & ((1 << need) - 1);
    }

    private function put(b:int):void {
      if (outLen >= outCap) {
        var nc:int = outCap * 2;
        var no:int = mem_alloc(nc);
        mem_copy(no, out, outLen);
        mem_free(out);
        out = no;
        outCap = nc;
      }
      mem_store_u8(out + outLen, b);
      outLen += 1;
    }

    private function decode(count:int, sym:int):int {
      var code:int = 0;
      var first:int = 0;
      var index:int = 0;
      var len:int = 1;
      while (len <= 15) {
        code = code | bits(1);
        var c:int = mem_load_i32(count + len * 4);
        if (code - c < first) { return mem_load_i32(sym + (index + (code - first)) * 4); }
        index += c;
        first += c;
        first = first << 1;
        code = code << 1;
        len += 1;
      }
      fail("bad code");
      return -1;
    }

    private function construct(count:int, sym:int, lengths:int, n:int):int {
      var i:int = 0;
      while (i <= 15) { mem_store_i32(count + i * 4, 0); i += 1; }
      i = 0;
      while (i < n) {
        var l:int = mem_load_i32(lengths + i * 4);
        mem_store_i32(count + l * 4, mem_load_i32(count + l * 4) + 1);
        i += 1;
      }
      if (mem_load_i32(count) == n) { return 0; }
      var left:int = 1;
      i = 1;
      while (i <= 15) {
        left = left << 1;
        left -= mem_load_i32(count + i * 4);
        if (left < 0) { return left; }
        i += 1;
      }
      mem_store_i32(offs + 4, 0);
      i = 1;
      while (i < 15) {
        mem_store_i32(offs + (i + 1) * 4, mem_load_i32(offs + i * 4) + mem_load_i32(count + i * 4));
        i += 1;
      }
      i = 0;
      while (i < n) {
        var ln:int = mem_load_i32(lengths + i * 4);
        if (ln != 0) {
          var o:int = mem_load_i32(offs + ln * 4);
          mem_store_i32(sym + o * 4, i);
          mem_store_i32(offs + ln * 4, o + 1);
        }
        i += 1;
      }
      return left;
    }

    private function codes():void {
      while (true) {
        var s:int = decode(lcount, lsym);
        if (s < 0) { fail("bad symbol"); }
        if (s < 256) {
          put(s);
        } else if (s == 256) {
          return;
        } else {
          s -= 257;
          if (s >= 29) { fail("bad length"); }
          var len:int = mem_load_i32(tables + s * 4) + bits(mem_load_i32(tables + (29 + s) * 4));
          var ds:int = decode(dcount, dsym);
          if (ds < 0 || ds >= 30) { fail("bad distance"); }
          var dist:int = mem_load_i32(tables + (58 + ds) * 4) + bits(mem_load_i32(tables + (88 + ds) * 4));
          if (dist > outLen) { fail("distance too far"); }
          var k:int = 0;
          while (k < len) {
            put(mem_load_u8(out + outLen - dist));
            k += 1;
          }
        }
      }
    }

    private function stored():void {
      bitbuf = 0;
      bitcnt = 0;
      if (inPos + 4 > srcLen) { fail("unexpected end"); }
      var len:int = mem_load_u8(src + inPos) | (mem_load_u8(src + inPos + 1) << 8);
      var nlen:int = mem_load_u8(src + inPos + 2) | (mem_load_u8(src + inPos + 3) << 8);
      if (len != (~nlen & 65535)) { fail("stored block length"); }
      inPos += 4;
      if (inPos + len > srcLen) { fail("unexpected end"); }
      var i:int = 0;
      while (i < len) { put(mem_load_u8(src + inPos + i)); i += 1; }
      inPos += len;
    }

    private function fixed():void {
      var lengths:int = mem_alloc(288 * 4);
      var i:int = 0;
      while (i < 144) { mem_store_i32(lengths + i * 4, 8); i += 1; }
      while (i < 256) { mem_store_i32(lengths + i * 4, 9); i += 1; }
      while (i < 280) { mem_store_i32(lengths + i * 4, 7); i += 1; }
      while (i < 288) { mem_store_i32(lengths + i * 4, 8); i += 1; }
      construct(lcount, lsym, lengths, 288);
      i = 0;
      while (i < 30) { mem_store_i32(lengths + i * 4, 5); i += 1; }
      construct(dcount, dsym, lengths, 30);
      mem_free(lengths);
      codes();
    }

    private function dynamicBlock():void {
      var nlen:int = bits(5) + 257;
      var ndist:int = bits(5) + 1;
      var ncode:int = bits(4) + 4;
      if (nlen > 286 || ndist > 30) { fail("too many codes"); }
      var lengths:int = mem_alloc(320 * 4);
      mem_fill(lengths, 0, 320 * 4);
      var order:Array = [16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15];
      var i:int = 0;
      while (i < ncode) { mem_store_i32(lengths + order[i] * 4, bits(3)); i += 1; }
      var err:int = construct(lcount, lsym, lengths, 19);
      if (err != 0) { mem_free(lengths); fail("bad code lengths"); }
      var idx:int = 0;
      mem_fill(lengths, 0, 320 * 4);
      while (idx < nlen + ndist) {
        var sym:int = decode(lcount, lsym);
        if (sym < 16) {
          mem_store_i32(lengths + idx * 4, sym);
          idx += 1;
        } else {
          var prev:int = 0;
          var rep:int;
          if (sym == 16) {
            if (idx == 0) { mem_free(lengths); fail("repeat without length"); }
            prev = mem_load_i32(lengths + (idx - 1) * 4);
            rep = 3 + bits(2);
          } else if (sym == 17) {
            rep = 3 + bits(3);
          } else {
            rep = 11 + bits(7);
          }
          if (idx + rep > nlen + ndist) { mem_free(lengths); fail("too many lengths"); }
          while (rep > 0) { mem_store_i32(lengths + idx * 4, prev); idx += 1; rep -= 1; }
        }
      }
      err = construct(lcount, lsym, lengths, nlen);
      if (err < 0) { mem_free(lengths); fail("bad literal codes"); }
      var dl:int = mem_alloc(32 * 4);
      i = 0;
      while (i < ndist) { mem_store_i32(dl + i * 4, mem_load_i32(lengths + (nlen + i) * 4)); i += 1; }
      err = construct(dcount, dsym, dl, ndist);
      mem_free(dl);
      mem_free(lengths);
      if (err < 0) { fail("bad distance codes"); }
      codes();
    }

    /** Decodes the deflate stream; the result is left in `out` / `outLen`. */
    public function run():ByteArray {
      var last:int;
      do {
        last = bits(1);
        var type:int = bits(2);
        if (type == 0) { stored(); }
        else if (type == 1) { fixed(); }
        else if (type == 2) { dynamicBlock(); }
        else { fail("bad block type"); }
      } while (last == 0);
      var result:ByteArray = new ByteArray();
      result.setBuffer(out, outCap, outLen);
      out = 0;
      return result;
    }

    public function get consumed():int { return inPos; }
  }

  internal function adler32(p:int, n:int):Number {
    var a:Number = 1;
    var b:Number = 0;
    var i:int = 0;
    while (i < n) {
      var stop:int = i + 5000 < n ? i + 5000 : n;
      while (i < stop) {
        a += mem_load_u8(p + i);
        b += a;
        i += 1;
      }
      a = a % 65521;
      b = b % 65521;
    }
    return b * 65536 + a;
  }

  /** Decompresses `n` bytes at `src`: a zlib stream when `wrapped`, raw deflate data otherwise. */
  internal function zlibRead(src:int, n:int, wrapped:Boolean):ByteArray {
    var start:int = 0;
    var body:int = n;
    if (wrapped) {
      if (n < 6) { throw new IOError("Error #2058: There was an error decompressing the data (short header).", 2058); }
      var cmf:int = mem_load_u8(src);
      var flg:int = mem_load_u8(src + 1);
      if ((cmf & 15) != 8 || (cmf * 256 + flg) % 31 != 0 || (flg & 32) != 0) {
        throw new IOError("Error #2058: There was an error decompressing the data (bad header).", 2058);
      }
      start = 2;
      body = n - 2;
    }
    var inf:Inflater = new Inflater(src + start, body);
    var result:ByteArray = inf.run();
    if (wrapped) {
      var at:int = src + start + inf.consumed;
      if (start + inf.consumed + 4 <= n) {
        var want:Number = ((mem_load_u8(at) * 256 + mem_load_u8(at + 1)) * 256 + mem_load_u8(at + 2)) * 256 + mem_load_u8(at + 3);
        if (adler32(result.pointer, result.length) != want) {
          throw new IOError("Error #2058: There was an error decompressing the data (checksum).", 2058);
        }
      }
    }
    return result;
  }

  /** Wraps `n` bytes at `src` in stored deflate blocks (a zlib stream when `wrapped`). */
  internal function zlibWrite(src:int, n:int, wrapped:Boolean):ByteArray {
    var blocks:int = n == 0 ? 1 : (n + 65534) / 65535;
    var total:int = n + blocks * 5 + (wrapped ? 6 : 0);
    var out:int = mem_alloc(total);
    var o:int = 0;
    var i:int = 0;
    if (wrapped) { mem_store_u8(out, 120); mem_store_u8(out + 1, 1); o = 2; }
    do {
      var len:int = n - i > 65535 ? 65535 : n - i;
      var last:int = i + len >= n ? 1 : 0;
      mem_store_u8(out + o, last);
      mem_store_u8(out + o + 1, len);
      mem_store_u8(out + o + 2, len >> 8);
      mem_store_u8(out + o + 3, ~len);
      mem_store_u8(out + o + 4, (~len) >> 8);
      mem_copy(out + o + 5, src + i, len);
      o += 5 + len;
      i += len;
    } while (i < n);
    if (wrapped) {
      var ad:Number = adler32(src, n);
      mem_store_u8(out + o, ad / 16777216);
      mem_store_u8(out + o + 1, ad / 65536);
      mem_store_u8(out + o + 2, ad / 256);
      mem_store_u8(out + o + 3, ad);
      o += 4;
    }
    var result:ByteArray = new ByteArray();
    result.setBuffer(out, total, o);
    return result;
  }
}
