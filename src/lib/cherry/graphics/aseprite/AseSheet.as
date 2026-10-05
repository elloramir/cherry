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

package cherry.graphics.aseprite {
  import cherry.graphics.Texture;

  /** Frames of a sprite packed on one RGBA image. */
  public class AseSheet {
    public var width:int;
    public var height:int;
    /** RGBA pixels, width x height x 4. */
    public var pixels:ByteArray = new ByteArray();
    /** One [x, y, width, height] per frame. */
    public var rects:Array = [];

    public function AseSheet(width:int, height:int) {
      this.width = width;
      this.height = height;
      pixels.length = width * height * 4;
    }

    /** Copies a w x h RGBA image to (x, y). */
    public function put(src:ByteArray, w:int, h:int, x:int, y:int):void {
      for (var row:int = 0; row < h; row++) {
        mem_copy(pixels.pointer + ((y + row) * width + x) * 4, src.pointer + row * w * 4, w * 4);
      }
    }

    /** Uploads the sheet to the GPU. */
    public function texture():Texture {
      return new Texture(pixels.pointer, width, height);
    }
  }
}
