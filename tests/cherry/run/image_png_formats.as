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
  import cherry.fs.FS;
  import cherry.graphics.image.Image;
  import cherry.graphics.image.Png;

  public class Main {
    private function px(image:Image, x:int, y:int):int {
      var p:int = image.data.pointer + (y * image.width + x) * 4;
      return __memLoadU8(p) * 16777216 + __memLoadU8(p + 1) * 65536 + __memLoadU8(p + 2) * 256 + __memLoadU8(p + 3);
    }

    private function rgba(r:int, g:int, b:int, a:int):int {
      return r * 16777216 + g * 65536 + b * 256 + a;
    }

    private function testGray4():void {
      var image:Image = Image.load("tests/cherry/fixtures/image/png_gray4.png");
      if (image.width != 5 || image.height != 3) { throw new Error("png_gray4 wrong dimensions"); }
      var expected:Vector.<int> = new Vector.<int>();
      var y:int = 0;
      while (y < 3) {
        var x:int = 0;
        while (x < 5) {
          var value:int = (x + y * 2) % 16;
          var scaled:int = (value * 255) / 15;
          expected.push(rgba(scaled, scaled, scaled, 255));
          x += 1;
        }
        y += 1;
      }
      y = 0;
      while (y < 3) {
        x = 0;
        while (x < 5) {
          var got:int = px(image, x, y);
          var want:int = expected[y * 5 + x];
          if (got != want) { throw new Error("png_gray4 mismatch at " + x + "," + y + ": " + got.toString(16) + " vs " + want.toString(16)); }
          x += 1;
        }
        y += 1;
      }
    }

    private function testGray1():void {
      var image:Image = Image.load("tests/cherry/fixtures/image/png_gray1.png");
      if (image.width != 7 || image.height != 3) { throw new Error("png_gray1 wrong dimensions"); }
      var pixels:Vector.<int> = new Vector.<int>();
      pixels.push(1); pixels.push(0); pixels.push(1); pixels.push(0); pixels.push(1); pixels.push(0); pixels.push(1);
      pixels.push(0); pixels.push(1); pixels.push(0); pixels.push(1); pixels.push(0); pixels.push(1); pixels.push(0);
      pixels.push(1); pixels.push(1); pixels.push(0); pixels.push(0); pixels.push(1); pixels.push(1); pixels.push(0);
      var y:int = 0;
      while (y < 3) {
        var x:int = 0;
        while (x < 7) {
          var bit:int = pixels[y * 7 + x];
          var scaled:int = bit * 255;
          var got:int = px(image, x, y);
          var want:int = rgba(scaled, scaled, scaled, 255);
          if (got != want) { throw new Error("png_gray1 mismatch at " + x + "," + y); }
          x += 1;
        }
        y += 1;
      }
    }

    private function testPal2():void {
      var image:Image = Image.load("tests/cherry/fixtures/image/png_pal2.png");
      if (image.width != 4 || image.height != 3) { throw new Error("png_pal2 wrong dimensions"); }
      var palette:Vector.<int> = new Vector.<int>();
      palette.push(rgba(255, 0, 0, 255));
      palette.push(rgba(0, 255, 0, 0));
      palette.push(rgba(0, 0, 255, 255));
      palette.push(rgba(128, 128, 128, 255));
      var indices:Vector.<int> = new Vector.<int>();
      indices.push(0); indices.push(1); indices.push(2); indices.push(3);
      indices.push(3); indices.push(2); indices.push(1); indices.push(0);
      indices.push(0); indices.push(0); indices.push(1); indices.push(1);
      var y:int = 0;
      while (y < 3) {
        var x:int = 0;
        while (x < 4) {
          var idx:int = indices[y * 4 + x];
          var want:int = palette[idx];
          var got:int = px(image, x, y);
          if (got != want) { throw new Error("png_pal2 mismatch at " + x + "," + y); }
          x += 1;
        }
        y += 1;
      }
    }

    private function testRgba16():void {
      var image:Image = Image.load("tests/cherry/fixtures/image/png_rgba16.png");
      if (image.width != 5 || image.height != 3) { throw new Error("png_rgba16 wrong dimensions"); }
      var y:int = 0;
      while (y < 3) {
        var x:int = 0;
        while (x < 5) {
          var r:int = (x * 10 + 5) * 256 + 100;
          var g:int = (y * 15 + 20) * 256 + 50;
          var b:int = ((x + y) * 8) * 256;
          var a:int = (255 - x * 30) * 256 + 200;
          var rHi:int = (r >> 8) & 0xff;
          var gHi:int = (g >> 8) & 0xff;
          var bHi:int = (b >> 8) & 0xff;
          var aHi:int = (a >> 8) & 0xff;
          var want:int = rgba(rHi, gHi, bHi, aHi);
          var got:int = px(image, x, y);
          if (got != want) { throw new Error("png_rgba16 mismatch at " + x + "," + y); }
          x += 1;
        }
        y += 1;
      }
    }

    private function testGray16():void {
      var image:Image = Image.load("tests/cherry/fixtures/image/png_gray16.png");
      if (image.width != 4 || image.height != 4) { throw new Error("png_gray16 wrong dimensions"); }
      var y:int = 0;
      while (y < 4) {
        var x:int = 0;
        while (x < 4) {
          var value:int = (x * 1000 + y * 2000) & 0xffff;
          var hi:int = (value >> 8) & 0xff;
          var got:int = px(image, x, y);
          var want:int = rgba(hi, hi, hi, 255);
          if (got != want) { throw new Error("png_gray16 mismatch at " + x + "," + y); }
          x += 1;
        }
        y += 1;
      }
    }

    private function testTrnsRgb():void {
      var image:Image = Image.load("tests/cherry/fixtures/image/png_trns_rgb.png");
      if (image.width != 4 || image.height != 3) { throw new Error("png_trns_rgb wrong dimensions"); }
      var pixels:Vector.<int> = new Vector.<int>();
      pixels.push(rgba(255, 0, 0, 0));
      pixels.push(rgba(0, 255, 0, 255));
      pixels.push(rgba(0, 0, 255, 255));
      pixels.push(rgba(128, 128, 128, 255));
      pixels.push(rgba(255, 0, 0, 0));
      pixels.push(rgba(255, 255, 0, 255));
      pixels.push(rgba(0, 255, 255, 255));
      pixels.push(rgba(255, 0, 0, 0));
      pixels.push(rgba(200, 100, 50, 255));
      pixels.push(rgba(255, 0, 0, 0));
      pixels.push(rgba(100, 200, 50, 255));
      pixels.push(rgba(50, 100, 200, 255));
      var y:int = 0;
      while (y < 3) {
        var x:int = 0;
        while (x < 4) {
          var want:int = pixels[y * 4 + x];
          var got:int = px(image, x, y);
          if (got != want) { throw new Error("png_trns_rgb mismatch at " + x + "," + y); }
          x += 1;
        }
        y += 1;
      }
    }

    private function testInterlaced():void {
      var image:Image = Image.load("tests/cherry/fixtures/image/png_interlaced.png");
      if (image.width != 9 || image.height != 7) { throw new Error("png_interlaced wrong dimensions"); }
      var y:int = 0;
      while (y < 7) {
        var x:int = 0;
        while (x < 9) {
          var r:int = (x * 28) % 256;
          var g:int = (y * 36) % 256;
          var b:int = ((x + y) * 18) % 256;
          var want:int = rgba(r, g, b, 255);
          var got:int = px(image, x, y);
          if (got != want) { throw new Error("png_interlaced mismatch at " + x + "," + y); }
          x += 1;
        }
        y += 1;
      }
    }

    private function testRoundTrip():void {
      var w:int = 41;
      var h:int = 23;
      var original:Image = new Image(w, h);
      var y:int = 0;
      while (y < h) {
        var x:int = 0;
        while (x < w) {
          var p:int = original.data.pointer + (y * w + x) * 4;
          __memStoreU8(p, (x * 6 + y * 7) % 256);
          __memStoreU8(p + 1, (x * 11 + y * 13) % 256);
          __memStoreU8(p + 2, (x * 17 + y * 19) % 256);
          __memStoreU8(p + 3, (x * 23 + y * 29) % 256);
          x += 1;
        }
        y += 1;
      }
      var encoded:ByteArray = Png.encode(original);
      var decoded:Image = Png.decode(encoded);
      if (decoded.width != w || decoded.height != h) { throw new Error("round-trip dimensions mismatch"); }
      y = 0;
      while (y < h) {
        x = 0;
        while (x < w) {
          var oP:int = original.data.pointer + (y * w + x) * 4;
          var dP:int = decoded.data.pointer + (y * w + x) * 4;
          var oVal:int = __memLoadU8(oP) * 16777216 + __memLoadU8(oP + 1) * 65536 + __memLoadU8(oP + 2) * 256 + __memLoadU8(oP + 3);
          var dVal:int = __memLoadU8(dP) * 16777216 + __memLoadU8(dP + 1) * 65536 + __memLoadU8(dP + 2) * 256 + __memLoadU8(dP + 3);
          if (oVal != dVal) { throw new Error("round-trip pixel mismatch at " + x + "," + y); }
          x += 1;
        }
        y += 1;
      }
      var encoderOutput:String = "/tmp/png_enc.png";
      FS.writeBytes(encoderOutput, encoded);
    }

    private function testErrors():void {
      var empty:ByteArray = new ByteArray();
      try {
        Png.decode(empty);
        throw new Error("should have thrown for empty");
      } catch (e:Error) {
        if (e.message != "not a PNG file") { throw new Error("wrong error for empty: " + e.message); }
      }
      var bad:ByteArray = new ByteArray();
      bad.length = 8;
      __memStoreU8(bad.pointer, 1);
      try {
        Png.decode(bad);
        throw new Error("should have thrown for bad sig");
      } catch (e:Error) {
        if (e.message != "not a PNG file") { throw new Error("wrong error for bad sig: " + e.message); }
      }
    }

    public function Main() {
      testGray4();
      testGray1();
      testPal2();
      testRgba16();
      testGray16();
      testTrnsRgb();
      testInterlaced();
      testRoundTrip();
      testErrors();
    }
  }
}
