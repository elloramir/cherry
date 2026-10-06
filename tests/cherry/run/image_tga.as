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
  import cherry.graphics.image.Tga;
  import cherry.fs.FS;

  public class Main {
    public function Main() {
      testRgba();
      testRgbRle();
      testGray();
      testPalette();
      testBottomUp();
      testRoundTrip();
      testTruncated();
      testUnsupported();
    }

    private function testRgba():void {
      var data:ByteArray = FS.readBytes("tests/cherry/fixtures/image/tga_rgba.tga");
      var img:Image = Tga.decode(data);

      if (img.width != 3 || img.height != 2) {
        throw new Error("RGBA: image size wrong");
      }

      var ptr:int = img.data.pointer;


      checkPixel(ptr, 0, 0, 0, 255, 255);
      checkPixel(ptr, 1, 0, 255, 0, 128);
      checkPixel(ptr, 2, 255, 0, 0, 64);
      checkPixel(ptr, 3, 0, 255, 255, 200);
      checkPixel(ptr, 4, 255, 0, 255, 100);
      checkPixel(ptr, 5, 255, 255, 0, 50);

      trace("testRgba pass");
    }

    private function testRgbRle():void {
      var data:ByteArray = FS.readBytes("tests/cherry/fixtures/image/tga_rgb_rle.tga");
      var img:Image = Tga.decode(data);

      if (img.width != 6 || img.height != 3) {
        throw new Error("RLE: image size wrong");
      }

      var ptr:int = img.data.pointer;




      checkPixel(ptr, 0, 0, 255, 255, 255);
      checkPixel(ptr, 1, 255, 0, 255, 255);
      checkPixel(ptr, 2, 255, 0, 255, 255);
      checkPixel(ptr, 3, 255, 0, 255, 255);
      checkPixel(ptr, 4, 0, 255, 255, 255);
      checkPixel(ptr, 5, 0, 255, 255, 255);
      checkPixel(ptr, 6, 0, 255, 0, 255);
      checkPixel(ptr, 7, 255, 0, 0, 255);
      checkPixel(ptr, 8, 255, 0, 0, 255);
      checkPixel(ptr, 9, 255, 0, 0, 255);
      checkPixel(ptr, 10, 255, 255, 0, 255);
      checkPixel(ptr, 11, 255, 255, 0, 255);
      checkPixel(ptr, 12, 255, 0, 0, 255);
      checkPixel(ptr, 13, 255, 0, 0, 255);
      checkPixel(ptr, 14, 255, 0, 0, 255);
      checkPixel(ptr, 15, 0, 255, 0, 255);
      checkPixel(ptr, 16, 0, 255, 0, 255);
      checkPixel(ptr, 17, 0, 255, 0, 255);

      trace("testRgbRle pass");
    }

    private function testGray():void {
      var data:ByteArray = FS.readBytes("tests/cherry/fixtures/image/tga_gray.tga");
      var img:Image = Tga.decode(data);

      if (img.width != 4 || img.height != 2) {
        throw new Error("Gray: image size wrong");
      }

      var ptr:int = img.data.pointer;



      checkPixel(ptr, 0, 255, 255, 255, 255);
      checkPixel(ptr, 1, 192, 192, 192, 255);
      checkPixel(ptr, 2, 128, 128, 128, 255);
      checkPixel(ptr, 3, 64, 64, 64, 255);
      checkPixel(ptr, 4, 0, 0, 0, 255);
      checkPixel(ptr, 5, 64, 64, 64, 255);
      checkPixel(ptr, 6, 128, 128, 128, 255);
      checkPixel(ptr, 7, 192, 192, 192, 255);

      trace("testGray pass");
    }

    private function testPalette():void {
      var data:ByteArray = FS.readBytes("tests/cherry/fixtures/image/tga_palette.tga");
      var img:Image = Tga.decode(data);

      if (img.width != 4 || img.height != 2) {
        throw new Error("Palette: image size wrong");
      }

      var ptr:int = img.data.pointer;



      checkPixel(ptr, 0, 0, 255, 255, 255);
      checkPixel(ptr, 1, 255, 0, 0, 255);
      checkPixel(ptr, 2, 0, 255, 0, 255);
      checkPixel(ptr, 3, 0, 0, 255, 255);
      checkPixel(ptr, 4, 0, 0, 255, 255);
      checkPixel(ptr, 5, 0, 255, 0, 255);
      checkPixel(ptr, 6, 255, 0, 0, 255);
      checkPixel(ptr, 7, 0, 255, 255, 255);

      trace("testPalette pass");
    }

    private function testBottomUp():void {
      var data:ByteArray = FS.readBytes("tests/cherry/fixtures/image/tga_bottomup.tga");
      var img:Image = Tga.decode(data);

      if (img.width != 2 || img.height != 3) {
        throw new Error("BottomUp: image size wrong");
      }

      var ptr:int = img.data.pointer;




      checkPixel(ptr, 0, 0, 0, 255, 255);
      checkPixel(ptr, 1, 0, 255, 255, 255);
      checkPixel(ptr, 2, 0, 255, 0, 255);
      checkPixel(ptr, 3, 255, 0, 0, 255);
      checkPixel(ptr, 4, 255, 255, 0, 255);
      checkPixel(ptr, 5, 255, 0, 255, 255);

      trace("testBottomUp pass");
    }

    private function testRoundTrip():void {
      var img:Image = new Image(31, 17);
      var ptr:int = img.data.pointer;

      var y:int = 0;
      while (y < 17) {
        var x:int = 0;
        while (x < 31) {
          var idx:int = (y * 31 + x) * 4;
          mem_store_u8(ptr + idx, (x * 8) & 255);
          mem_store_u8(ptr + idx + 1, (y * 15) & 255);
          mem_store_u8(ptr + idx + 2, ((x + y) * 4) & 255);
          mem_store_u8(ptr + idx + 3, ((x * y) >> 1) & 255);
          x += 1;
        }
        y += 1;
      }

      var encoded:ByteArray = Tga.encode(img);
      var decoded:Image = Tga.decode(encoded);

      if (decoded.width != 31 || decoded.height != 17) {
        throw new Error("RoundTrip: size mismatch");
      }

      var decoded_ptr:int = decoded.data.pointer;
      var equal:Boolean = true;
      var i:int = 0;
      while (i < img.data.length) {
        if (mem_load_u8(ptr + i) != mem_load_u8(decoded_ptr + i)) {
          equal = false;
          break;
        }
        i += 1;
      }

      if (!equal) {
        throw new Error("RoundTrip: data mismatch");
      }

      trace("testRoundTrip pass");
    }

    private function testTruncated():void {
      var data:ByteArray = FS.readBytes("tests/cherry/fixtures/image/tga_rgba.tga");
      data.length = 10;

      var ok:Boolean = false;
      try {
        Tga.decode(data);
      } catch (e:Error) {
        if (e.message.indexOf("truncated") >= 0) {
          ok = true;
        }
      }

      if (!ok) {
        throw new Error("Truncated: did not throw correct error");
      }

      trace("testTruncated pass");
    }

    private function testUnsupported():void {
      var data:ByteArray = new ByteArray();
      data.length = 18;
      var at:int = data.pointer;

      mem_store_u8(at, 0);
      mem_store_u8(at + 1, 0);
      mem_store_u8(at + 2, 32);
      mem_store_u8(at + 3, 0);
      mem_store_u8(at + 4, 0);
      mem_store_u8(at + 5, 0);
      mem_store_u8(at + 6, 0);
      mem_store_u8(at + 7, 0);
      mem_store_u8(at + 8, 0);
      mem_store_u8(at + 9, 0);
      mem_store_u8(at + 10, 1);
      mem_store_u8(at + 11, 0);
      mem_store_u8(at + 12, 1);
      mem_store_u8(at + 13, 0);
      mem_store_u8(at + 14, 1);
      mem_store_u8(at + 15, 0);
      mem_store_u8(at + 16, 32);
      mem_store_u8(at + 17, 0);

      var ok:Boolean = false;
      try {
        Tga.decode(data);
      } catch (e:Error) {
        if (e.message.indexOf("unsupported") >= 0) {
          ok = true;
        }
      }

      if (!ok) {
        throw new Error("Unsupported: did not throw correct error");
      }

      trace("testUnsupported pass");
    }

    private function checkPixel(ptr:int, idx:int, r:int, g:int, b:int, a:int):void {
      var offset:int = idx * 4;
      var r_actual:int = mem_load_u8(ptr + offset);
      var g_actual:int = mem_load_u8(ptr + offset + 1);
      var b_actual:int = mem_load_u8(ptr + offset + 2);
      var a_actual:int = mem_load_u8(ptr + offset + 3);

      if (r_actual != r || g_actual != g || b_actual != b || a_actual != a) {
        throw new Error("Pixel " + idx + " mismatch: expected " + r + "," + g + "," + b + "," + a +
                        " got " + r_actual + "," + g_actual + "," + b_actual + "," + a_actual);
      }
    }
  }
}
