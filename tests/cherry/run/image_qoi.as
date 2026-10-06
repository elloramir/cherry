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
  import cherry.graphics.image.Qoi;
  import cherry.fs.FS;

  public class Main {
    private function check(name:String, got:*, want:*):void {
      if (got != want) { throw new Error(name + ": got " + got + ", want " + want); }
    }

    private function checkPixel(name:String, img:Image, x:int, y:int, r:int, g:int, b:int, a:int):void {
      var idx:int = (y * img.width + x) * 4;
      var ptr:int = img.data.pointer + idx;
      var pr:int = mem_load_u8(ptr);
      var pg:int = mem_load_u8(ptr + 1);
      var pb:int = mem_load_u8(ptr + 2);
      var pa:int = mem_load_u8(ptr + 3);
      if (pr != r || pg != g || pb != b || pa != a) {
        throw new Error(name + " (" + x + "," + y + "): got (" + pr + "," + pg + "," + pb + "," + pa + "), want (" + r + "," + g + "," + b + "," + a + ")");
      }
    }

    private function testDecode4x3():void {
      var data:ByteArray = FS.readBytes("tests/cherry/fixtures/image/qoi_4x3.qoi");
      var img:Image = Qoi.decode(data);
      check("4x3 width", img.width, 4);
      check("4x3 height", img.height, 3);

      checkPixel("4x3 (0,0)", img, 0, 0, 255, 0, 0, 255);
      checkPixel("4x3 (1,0)", img, 1, 0, 255, 0, 0, 255);
      checkPixel("4x3 (2,0)", img, 2, 0, 254, 1, 1, 255);
      checkPixel("4x3 (3,0)", img, 3, 0, 200, 100, 150, 255);

      checkPixel("4x3 (0,1)", img, 0, 1, 200, 100, 150, 255);
      checkPixel("4x3 (1,1)", img, 1, 1, 201, 101, 151, 255);
      checkPixel("4x3 (2,1)", img, 2, 1, 100, 100, 100, 255);
      checkPixel("4x3 (3,1)", img, 3, 1, 100, 100, 100, 128);

      checkPixel("4x3 (0,2)", img, 0, 2, 50, 50, 50, 255);
      checkPixel("4x3 (1,2)", img, 1, 2, 50, 50, 50, 255);
      checkPixel("4x3 (2,2)", img, 2, 2, 60, 60, 60, 255);
      checkPixel("4x3 (3,2)", img, 3, 2, 70, 70, 70, 200);
    }

    private function testDecodeRGB():void {
      var data:ByteArray = FS.readBytes("tests/cherry/fixtures/image/qoi_rgb.qoi");
      var img:Image = Qoi.decode(data);
      check("rgb width", img.width, 5);
      check("rgb height", img.height, 2);

      checkPixel("rgb (0,0)", img, 0, 0, 255, 0, 0, 255);
      checkPixel("rgb (1,0)", img, 1, 0, 0, 255, 0, 255);
      checkPixel("rgb (2,0)", img, 2, 0, 0, 0, 255, 255);
      checkPixel("rgb (3,0)", img, 3, 0, 255, 255, 0, 255);
      checkPixel("rgb (4,0)", img, 4, 0, 255, 0, 255, 255);

      checkPixel("rgb (0,1)", img, 0, 1, 0, 255, 255, 255);
      checkPixel("rgb (1,1)", img, 1, 1, 128, 128, 128, 255);
      checkPixel("rgb (2,1)", img, 2, 1, 200, 100, 50, 255);
      checkPixel("rgb (3,1)", img, 3, 1, 100, 200, 50, 255);
      checkPixel("rgb (4,1)", img, 4, 1, 50, 100, 200, 255);
    }

    private function testSimpleEncode():void {
      var img:Image = new Image(2, 2);
      var ptr:int = img.data.pointer;

      mem_store_u8(ptr + 0, 255);  // pixel 0: red
      mem_store_u8(ptr + 1, 0);
      mem_store_u8(ptr + 2, 0);
      mem_store_u8(ptr + 3, 255);

      mem_store_u8(ptr + 4, 255);  // pixel 1: red
      mem_store_u8(ptr + 5, 0);
      mem_store_u8(ptr + 6, 0);
      mem_store_u8(ptr + 7, 255);

      mem_store_u8(ptr + 8, 0);    // pixel 2: green
      mem_store_u8(ptr + 9, 255);
      mem_store_u8(ptr + 10, 0);
      mem_store_u8(ptr + 11, 255);

      mem_store_u8(ptr + 12, 0);   // pixel 3: green
      mem_store_u8(ptr + 13, 255);
      mem_store_u8(ptr + 14, 0);
      mem_store_u8(ptr + 15, 255);

      var encoded:ByteArray = Qoi.encode(img);
      check("encoded size", encoded.length > 14, true);

      var decoded:Image = Qoi.decode(encoded);
      checkPixel("simple (0,0)", decoded, 0, 0, 255, 0, 0, 255);
      checkPixel("simple (1,0)", decoded, 1, 0, 255, 0, 0, 255);
      checkPixel("simple (0,1)", decoded, 0, 1, 0, 255, 0, 255);
      checkPixel("simple (1,1)", decoded, 1, 1, 0, 255, 0, 255);
    }

    private function testRoundTrip():void {
      var w:int = 64;
      var h:int = 48;
      var img:Image = new Image(w, h);

      var seed:int = 42;
      for (var y:int = 0; y < h; y++) {
        for (var x:int = 0; x < w; x++) {
          var idx:int = (y * w + x) * 4;
          var ptr:int = img.data.pointer + idx;

          var r:int = (x * 4) & 0xFF;
          var g:int = (y * 5) & 0xFF;
          var b:int = ((x + y) * 3) & 0xFF;
          var a:int = ((seed >> 8) & 0xFF) | 0x80;

          mem_store_u8(ptr, r);
          mem_store_u8(ptr + 1, g);
          mem_store_u8(ptr + 2, b);
          mem_store_u8(ptr + 3, a);

          seed = (seed * 75 + 74) % 65537;
        }
      }

      var encoded:ByteArray = Qoi.encode(img);
      var decoded:Image = Qoi.decode(encoded);

      check("roundtrip width", decoded.width, w);
      check("roundtrip height", decoded.height, h);

      for (var py:int = 0; py < h; py++) {
        for (var px:int = 0; px < w; px++) {
          var origIdx:int = (py * w + px) * 4;
          var origPtr:int = img.data.pointer + origIdx;
          var decIdx:int = (py * w + px) * 4;
          var decPtr:int = decoded.data.pointer + decIdx;

          var orig_r:int = mem_load_u8(origPtr);
          var orig_g:int = mem_load_u8(origPtr + 1);
          var orig_b:int = mem_load_u8(origPtr + 2);
          var orig_a:int = mem_load_u8(origPtr + 3);

          var dec_r:int = mem_load_u8(decPtr);
          var dec_g:int = mem_load_u8(decPtr + 1);
          var dec_b:int = mem_load_u8(decPtr + 2);
          var dec_a:int = mem_load_u8(decPtr + 3);

          if (orig_r != dec_r || orig_g != dec_g || orig_b != dec_b || orig_a != dec_a) {
            throw new Error("roundtrip pixel (" + px + "," + py + "): got (" + dec_r + "," + dec_g + "," + dec_b + "," + dec_a + "), want (" + orig_r + "," + orig_g + "," + orig_b + "," + orig_a + ")");
          }
        }
      }
    }

    private function testTruncated():void {
      var data:ByteArray = FS.readBytes("tests/cherry/fixtures/image/qoi_4x3.qoi");
      var cut:ByteArray = new ByteArray();
      cut.length = data.length - 10;
      var cutPtr:int = cut.pointer;
      var dataPtr:int = data.pointer;
      var i:int = 0;
      while (i < data.length - 10) {
        mem_store_u8(cutPtr + i, mem_load_u8(dataPtr + i));
        i += 1;
      }

      try {
        Qoi.decode(cut);
        throw new Error("truncated file should throw");
      } catch (e:Error) {
        check("truncated error message contains info", e.message.indexOf("QOI") >= 0, true);
      }
    }

    private function testBadMagic():void {
      var data:ByteArray = new ByteArray();
      data.length = 14;
      mem_store_u8(data.pointer, 255);
      mem_store_u8(data.pointer + 1, 255);
      mem_store_u8(data.pointer + 2, 255);
      mem_store_u8(data.pointer + 3, 255);
      mem_store_u8(data.pointer + 12, 4);
      mem_store_u8(data.pointer + 13, 0);

      try {
        Qoi.decode(data);
        throw new Error("bad magic should throw");
      } catch (e:Error) {
        check("bad magic error", e.message.indexOf("not a QOI") >= 0, true);
      }
    }

    private function test1x1():void {
      var img:Image = new Image(1, 1);
      var ptr:int = img.data.pointer;
      mem_store_u8(ptr, 123);
      mem_store_u8(ptr + 1, 45);
      mem_store_u8(ptr + 2, 67);
      mem_store_u8(ptr + 3, 89);

      var encoded:ByteArray = Qoi.encode(img);
      check("1x1 encoded length", encoded.length > 14, true);

      var decoded:Image = Qoi.decode(encoded);
      checkPixel("1x1 decoded", decoded, 0, 0, 123, 45, 67, 89);
    }

    private function testEncoderMatch():void {
      var data:ByteArray = FS.readBytes("tests/cherry/fixtures/image/qoi_4x3.qoi");
      var img:Image = Qoi.decode(data);
      var encoded:ByteArray = Qoi.encode(img);

      check("encoder output length", encoded.length, data.length);

      var origPtr:int = data.pointer;
      var encPtr:int = encoded.pointer;
      for (var i:int = 0; i < data.length; i++) {
        var origByte:int = mem_load_u8(origPtr + i);
        var encByte:int = mem_load_u8(encPtr + i);
        if (origByte != encByte) {
          throw new Error("encoder byte mismatch at offset " + i + ": got " + encByte + ", want " + origByte);
        }
      }
    }

    public function Main() {
      testDecode4x3();
      trace("test 4x3 passed");
      testDecodeRGB();
      trace("test RGB passed");
      testSimpleEncode();
      trace("test simple encode passed");
      testRoundTrip();
      trace("test roundtrip passed");
      testTruncated();
      trace("test truncated passed");
      testBadMagic();
      trace("test bad magic passed");
      test1x1();
      trace("test 1x1 passed");
      testEncoderMatch();
      trace("test encoder match passed");
      trace("image_qoi ok");
    }
  }
}
