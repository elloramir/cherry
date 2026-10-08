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
  import cherry.graphics.image.Image;
  import cherry.graphics.image.Bmp;
  import cherry.fs.FS;

  public class Main {
    public function Main() {
      testBmp24();
      testBmp32();
      testBmp8();
      testBmp4();
      testBmpTopdown();
      testRoundTrip();
      testTruncated();
      testBadMagic();
      testUnsupportedCompression();
      trace("OK");
    }

    private function testBmp24():void {
      var data:ByteArray = FS.readBytes("tests/cherry/fixtures/image/bmp_24.bmp");
      var img:Image = Bmp.decode(data);
      data.dispose();
      if (img.width != 3 || img.height != 2) { throw new Error("bmp_24 size"); }
      var p:int = img.data.pointer;
      var row0:int = p;
      var row1:int = p + 3 * 4;
      checkPixel(row0 + 0 * 4, 255, 255, 0, 255);
      checkPixel(row0 + 1 * 4, 255, 0, 255, 255);
      checkPixel(row0 + 2 * 4, 0, 255, 255, 255);
      checkPixel(row1 + 0 * 4, 255, 0, 0, 255);
      checkPixel(row1 + 1 * 4, 0, 255, 0, 255);
      checkPixel(row1 + 2 * 4, 0, 0, 255, 255);
      img.dispose();
    }

    private function testBmp32():void {
      var data:ByteArray = FS.readBytes("tests/cherry/fixtures/image/bmp_32.bmp");
      var img:Image = Bmp.decode(data);
      data.dispose();
      if (img.width != 2 || img.height != 2) { throw new Error("bmp_32 size"); }
      var p:int = img.data.pointer;
      var row0:int = p;
      var row1:int = p + 2 * 4;
      checkPixel(row0 + 0 * 4, 0, 0, 0, 255);
      checkPixel(row0 + 1 * 4, 255, 255, 255, 128);
      checkPixel(row1 + 0 * 4, 0, 0, 255, 0);
      checkPixel(row1 + 1 * 4, 0, 255, 0, 64);
      img.dispose();
    }

    private function testBmp8():void {
      var data:ByteArray = FS.readBytes("tests/cherry/fixtures/image/bmp_8.bmp");
      var img:Image = Bmp.decode(data);
      data.dispose();
      if (img.width != 4 || img.height != 2) { throw new Error("bmp_8 size"); }
      var p:int = img.data.pointer;
      var row0:int = p;
      var row1:int = p + 4 * 4;
      checkPixel(row0 + 0 * 4, 0, 255, 0, 255);
      checkPixel(row0 + 1 * 4, 0, 0, 255, 255);
      checkPixel(row0 + 2 * 4, 0, 255, 255, 255);
      checkPixel(row0 + 3 * 4, 255, 0, 0, 255);
      checkPixel(row1 + 0 * 4, 255, 0, 0, 255);
      checkPixel(row1 + 1 * 4, 0, 255, 0, 255);
      checkPixel(row1 + 2 * 4, 0, 0, 255, 255);
      checkPixel(row1 + 3 * 4, 0, 255, 255, 255);
      img.dispose();
    }

    private function testBmp4():void {
      var data:ByteArray = FS.readBytes("tests/cherry/fixtures/image/bmp_4.bmp");
      var img:Image = Bmp.decode(data);
      data.dispose();
      if (img.width != 5 || img.height != 2) { throw new Error("bmp_4 size"); }
      var p:int = img.data.pointer;
      var row0:int = p;
      var row1:int = p + 5 * 4;
      var stride:int = ((5 * 4 + 31) / 32) * 4;
      checkPixel(row0 + 0 * 4, 80, 80, 80, 255);
      checkPixel(row0 + 1 * 4, 96, 96, 96, 255);
      checkPixel(row0 + 2 * 4, 112, 112, 112, 255);
      checkPixel(row0 + 3 * 4, 128, 128, 128, 255);
      checkPixel(row0 + 4 * 4, 144, 144, 144, 255);
      checkPixel(row1 + 0 * 4, 16, 16, 16, 255);
      checkPixel(row1 + 1 * 4, 0, 0, 0, 255);
      checkPixel(row1 + 2 * 4, 48, 48, 48, 255);
      checkPixel(row1 + 3 * 4, 32, 32, 32, 255);
      checkPixel(row1 + 4 * 4, 80, 80, 80, 255);
      img.dispose();
    }

    private function testBmpTopdown():void {
      var data:ByteArray = FS.readBytes("tests/cherry/fixtures/image/bmp_topdown.bmp");
      var img:Image = Bmp.decode(data);
      data.dispose();
      if (img.width != 2 || img.height != 3) { throw new Error("bmp_topdown size"); }
      var p:int = img.data.pointer;
      var row0:int = p;
      var row1:int = p + 2 * 4;
      var row2:int = p + 4 * 4;
      checkPixel(row0 + 0 * 4, 255, 0, 0, 255);
      checkPixel(row0 + 1 * 4, 0, 255, 0, 255);
      checkPixel(row1 + 0 * 4, 0, 0, 255, 255);
      checkPixel(row1 + 1 * 4, 0, 255, 255, 255);
      checkPixel(row2 + 0 * 4, 255, 255, 255, 255);
      checkPixel(row2 + 1 * 4, 0, 0, 0, 255);
      img.dispose();
    }

    private function testRoundTrip():void {
      var w:int = 37;
      var h:int = 29;
      var img:Image = new Image(w, h);
      var seed:int = 1;
      var y:int = 0;
      while (y < h) {
        var x:int = 0;
        while (x < w) {
          var idx:int = y * w + x;
          var p:int = img.data.pointer + idx * 4;
          var grad:int = ((x * 255) / w) + ((y * 255) / h);
          seed = (seed * 75 + 74) % 65537;
          var noise:int = seed & 255;
          __memStoreU8(p, (grad + noise) & 255);
          __memStoreU8(p + 1, (grad - noise + 256) & 255);
          __memStoreU8(p + 2, (grad * 2) & 255);
          __memStoreU8(p + 3, (grad * 3) & 255);
          x += 1;
        }
        y += 1;
      }
      var bmp:ByteArray = Bmp.encode(img);
      var decoded:Image = Bmp.decode(bmp);
      bmp.dispose();
      if (decoded.width != w || decoded.height != h) { throw new Error("round trip size"); }
      var srcPtr:int = img.data.pointer;
      var dstPtr:int = decoded.data.pointer;
      var i:int = 0;
      while (i < w * h * 4) {
        var sv:int = __memLoadU8(srcPtr + i);
        var dv:int = __memLoadU8(dstPtr + i);
        if (sv != dv) { throw new Error("round trip mismatch at " + i); }
        i += 1;
      }
      img.dispose();
      decoded.dispose();
    }

    private function testTruncated():void {
      var data:ByteArray = FS.readBytes("tests/cherry/fixtures/image/bmp_24.bmp");
      var truncated:ByteArray = new ByteArray();
      truncated.length = Math.max(1, data.length - 10);
      __memCopy(truncated.pointer, data.pointer, truncated.length);
      data.dispose();
      var thrown:Boolean = false;
      try {
        Bmp.decode(truncated);
      } catch (e:Error) {
        thrown = true;
      }
      truncated.dispose();
      if (!thrown) { throw new Error("truncated should throw"); }
    }

    private function testBadMagic():void {
      var data:ByteArray = new ByteArray();
      data.length = 14;
      __memStoreU8(data.pointer, 66);
      __memStoreU8(data.pointer + 1, 65);
      var thrown:Boolean = false;
      try {
        Bmp.decode(data);
      } catch (e:Error) {
        thrown = true;
      }
      data.dispose();
      if (!thrown) { throw new Error("bad magic should throw"); }
    }

    private function testUnsupportedCompression():void {
      var data:ByteArray = FS.readBytes("tests/cherry/fixtures/image/bmp_24.bmp");
      var p:int = data.pointer;
      __memStoreU8(p + 14 + 16, 1);
      var thrown:Boolean = false;
      try {
        Bmp.decode(data);
      } catch (e:Error) {
        var msg:String = e.toString();
        if (msg.indexOf("unsupported") < 0) { throw new Error("error should say unsupported"); }
        thrown = true;
      }
      data.dispose();
      if (!thrown) { throw new Error("unsupported compression should throw"); }
    }

    private function checkPixel(p:int, r:int, g:int, b:int, a:int):void {
      var pr:int = __memLoadU8(p);
      var pg:int = __memLoadU8(p + 1);
      var pb:int = __memLoadU8(p + 2);
      var pa:int = __memLoadU8(p + 3);
      if (pr != r || pg != g || pb != b || pa != a) {
        throw new Error("pixel mismatch: got (" + pr + "," + pg + "," + pb + "," + pa + ") expected (" + r + "," + g + "," + b + "," + a + ")");
      }
    }
  }
}
