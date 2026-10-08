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
  import cherry.fs.FS;
  import cherry.math.Rect;

  /**
   * A picture in memory: `width` x `height` pixels as RGBA bytes (`data`). Nothing here touches the GPU; make a
   * texture with `new Texture(...)` from `data.pointer` to draw it.
   *
   * <pre>
   * var image:Image = Image.load("hero.png");
   * var texture:Texture = new Texture(image.data.pointer, image.width, image.height);
   * </pre>
   */
  public class Image {
    /** Width in pixels. */
    public var width:int;
    /** Height in pixels. */
    public var height:int;
    /** 4 bytes per pixel (red, green, blue, alpha), row after row from the top. */
    public var data:ByteArray;

    /** A transparent black image. */
    public function Image(width:int, height:int) {
      if (width < 1 || height < 1) { throw new RangeError("invalid image size " + width + "x" + height); }
      this.width = width;
      this.height = height;
      data = new ByteArray();
      data.length = width * height * 4;
    }

    /** Reads an image file; the format is found from the bytes, see `decode`. */
    public static function load(path:String):Image {
      return decode(FS.readBytes(path));
    }

    /** Writes the image to `path`; the format comes from the extension, see `encode`. */
    public function save(path:String):void {
      var dot:int = path.lastIndexOf(".");
      FS.writeBytes(path, encode(dot < 0 ? "" : path.substr(dot + 1)));
    }

    /**
     * Copies the rectangle (`sx`, `sy`, `w`, `h`) of `src` to (`dx`, `dy`), pixels and all, without blending. What falls outside
     * either image is left out.
     */
    public function blit(src:Image, sx:int, sy:int, w:int, h:int, dx:int, dy:int):void {
      if (sx < 0) { dx -= sx; w += sx; sx = 0; }
      if (sy < 0) { dy -= sy; h += sy; sy = 0; }
      if (dx < 0) { sx -= dx; w += dx; dx = 0; }
      if (dy < 0) { sy -= dy; h += dy; dy = 0; }
      if (sx + w > src.width) { w = src.width - sx; }
      if (sy + h > src.height) { h = src.height - sy; }
      if (dx + w > width) { w = width - dx; }
      if (dy + h > height) { h = height - dy; }
      if (w <= 0 || h <= 0) { return; }
      for (var row:int = 0; row < h; row++) {
        __memCopy(data.pointer + ((dy + row) * width + dx) * 4, src.data.pointer + ((sy + row) * src.width + sx) * 4, w * 4);
      }
    }

    /** The smallest rectangle that holds every pixel that is not fully transparent, or null when there is none. */
    public function opaqueBounds():Rect {
      var left:int = width;
      var top:int = height;
      var right:int = -1;
      var bottom:int = -1;
      var p:int = data.pointer;
      for (var y:int = 0; y < height; y++) {
        for (var x:int = 0; x < width; x++) {
          if (__memLoadU8(p + (y * width + x) * 4 + 3) != 0) {
            if (x < left) { left = x; }
            if (x > right) { right = x; }
            if (y < top) { top = y; }
            bottom = y;
          }
        }
      }
      return right < 0 ? null : new Rect(left, top, right - left + 1, bottom - top + 1);
    }

    /** Frees the pixels. */
    public function dispose():void {
      data.dispose();
    }

    /**
     * Decodes PNG, JPEG, QOI, BMP or TGA data (JPEG: baseline only), told apart by their first bytes (TGA has no signature, so it is what
     * remains). Throws an Error that says what is wrong or unsupported.
     */
    public static function decode(src:ByteArray):Image {
      var at:int = src.pointer;
      if (src.length >= 4 && __memLoadU8(at) == 137 && __memLoadU8(at + 1) == 80) { return Png.decode(src); }
      if (src.length >= 4 && __memLoadU8(at) == 255 && __memLoadU8(at + 1) == 216) { return Jpeg.decode(src); }
      if (src.length >= 4 && __memLoadU8(at) == 113 && __memLoadU8(at + 1) == 111 && __memLoadU8(at + 2) == 105 && __memLoadU8(at + 3) == 102) { return Qoi.decode(src); }
      if (src.length >= 2 && __memLoadU8(at) == 66 && __memLoadU8(at + 1) == 77) { return Bmp.decode(src); }
      return Tga.decode(src);
    }

    /** The file bytes of the image in `format`: "png", "qoi", "bmp" or "tga" (any case). */
    public function encode(format:String):ByteArray {
      var f:String = format.toLowerCase();
      if (f == "png") { return Png.encode(this); }
      if (f == "qoi") { return Qoi.encode(this); }
      if (f == "bmp") { return Bmp.encode(this); }
      if (f == "tga") { return Tga.encode(this); }
      throw new ArgumentError("unknown image format \"" + format + "\"");
    }
  }
}
