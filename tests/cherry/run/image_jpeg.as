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
  import cherry.graphics.image.Jpeg;
  import cherry.test.Assert;

  public class Main {
    private function compare(name:String, width:int, height:int):void {
      var dir:String = "tests/cherry/fixtures/image/";
      var image:Image = Image.load(dir + name + ".jpg");
      var want:ByteArray = FS.readBytes(dir + name + ".rgba");
      if (image.width != width || image.height != height) { throw new Error(name + ": size " + image.width + "x" + image.height); }
      var worst:int = 0;
      var i:int = 0;
      while (i < width * height * 4) {
        var d:int = Math.abs(mem_load_u8(image.data.pointer + i) - mem_load_u8(want.pointer + i));
        if (d > worst) { worst = d; }
        i += 1;
      }
      if (worst > 3) { throw new Error(name + ": differs from libjpeg by " + worst); }
    }

    public function Main() {
      compare("jpg_444", 21, 13);
      compare("jpg_420", 21, 13);
      compare("jpg_422", 21, 13);
      compare("jpg_gray", 21, 13);
      compare("jpg_restart", 40, 24);
      var data:ByteArray = FS.readBytes("tests/cherry/fixtures/image/jpg_444.jpg");
      Assert.throws("progressive", "Error: progressive JPEG is not supported", function():void { Jpeg.decode(FS.readBytes("tests/cherry/fixtures/image/jpg_progressive.jpg")); });
      Assert.throws("not jpeg", "Error: not a JPEG file", function():void { Jpeg.decode(new ByteArray()); });
      data.length = 200;
      Assert.throws("truncated", "Error: JPEG data is truncated", function():void { Jpeg.decode(data); });
      trace("jpeg ok");
    }
  }
}
