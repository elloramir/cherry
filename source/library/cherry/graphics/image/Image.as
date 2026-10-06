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

  /**
   * A picture in memory: `width` x `height` pixels as RGBA bytes (`data`). Nothing here touches the GPU; make a
   * `Texture` from `data.pointer` to draw it.
   *
   * <pre>
   * var image:Image = Image.load("hero.png");
   * var texture:Texture = new Texture(gpu, image.data.pointer, image.width, image.height);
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
      if (src.length >= 4 && mem_load_u8(at) == 137 && mem_load_u8(at + 1) == 80) { return Png.decode(src); }
      if (src.length >= 4 && mem_load_u8(at) == 255 && mem_load_u8(at + 1) == 216) { return Jpeg.decode(src); }
      if (src.length >= 4 && mem_load_u8(at) == 113 && mem_load_u8(at + 1) == 111 && mem_load_u8(at + 2) == 105 && mem_load_u8(at + 3) == 102) { return Qoi.decode(src); }
      if (src.length >= 2 && mem_load_u8(at) == 66 && mem_load_u8(at + 1) == 77) { return Bmp.decode(src); }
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
