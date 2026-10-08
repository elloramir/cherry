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

package cherry.graphics {
  /**
   * An image in video memory: the name OpenGL gave it and its size. Needs the window: from its init event on. `Batcher` draws from
   * it; a `FrameBuffer` has one that it draws into.
   *
   * <pre>
   * var hero:Texture = new Texture(image.data.pointer, image.width, image.height);
   * batcher.texture(hero, 40, 40);
   * hero.dispose();
   * </pre>
   */
  public class Texture {
    /** The name of the texture in OpenGL. */
    public var id:int;
    /** Width in pixels. */
    public var width:int;
    /** Height in pixels. */
    public var height:int;
    /** True when it is stored upside down (what a `FrameBuffer` draws into is): sample it with the v coordinate inverted, as `Batcher` does. */
    public var flipped:Boolean;

    /**
     * Uploads RGBA pixels (`pixels` is a pointer into linear memory, `width * height * 4` bytes, the first row on top); a `pixels` of
     * 0 makes it blank. Sampling is nearest unless `smooth`. Throws an Error when the driver says it is wrong.
     */
    public function Texture(pixels:int, width:int, height:int, smooth:Boolean = false) {
      this.width = width;
      this.height = height;
      for (var pending:int = 0; pending < 16 && OpenGL.getError() != OpenGL.NO_ERROR; pending++) {}
      id = OpenGL.genTexture();
      OpenGL.bindTexture(OpenGL.TEXTURE_2D, id);
      OpenGL.pixelStorei(OpenGL.UNPACK_ALIGNMENT, 1);
      OpenGL.texImage2D(OpenGL.TEXTURE_2D, 0, OpenGL.RGBA8, width, height, 0, OpenGL.RGBA, OpenGL.UNSIGNED_BYTE, pixels);
      OpenGL.texParameteri(OpenGL.TEXTURE_2D, OpenGL.TEXTURE_MIN_FILTER, smooth ? OpenGL.LINEAR : OpenGL.NEAREST);
      OpenGL.texParameteri(OpenGL.TEXTURE_2D, OpenGL.TEXTURE_MAG_FILTER, smooth ? OpenGL.LINEAR : OpenGL.NEAREST);
      OpenGL.texParameteri(OpenGL.TEXTURE_2D, OpenGL.TEXTURE_WRAP_S, OpenGL.CLAMP_TO_EDGE);
      OpenGL.texParameteri(OpenGL.TEXTURE_2D, OpenGL.TEXTURE_WRAP_T, OpenGL.CLAMP_TO_EDGE);
      if (OpenGL.getError() != OpenGL.NO_ERROR) {
        OpenGL.deleteTexture(id);
        id = 0;
        throw new Error("could not create a " + width + "x" + height + " texture");
      }
    }

    /** Frees it. */
    public function dispose():void {
      if (id != 0) { OpenGL.deleteTexture(id); }
      id = 0;
    }
  }
}
