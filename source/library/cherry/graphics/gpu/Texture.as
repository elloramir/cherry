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

package cherry.graphics.gpu {
  import cherry.graphics.image.Image;
  /** Image stored on the GPU. */
  public class Texture {
    private var device:GPU;
    internal var handle:int;
    internal var drawable:Boolean;
    /** True when the image is stored upside down (a render target on some backends): sample it with the v coordinate inverted. */
    public var flipped:Boolean;
    /** Width in pixels. */
    public var width:int;
    /** Height in pixels. */
    public var height:int;

    /**
     * Uploads RGBA pixels (`pixels` is a pointer into linear memory). With 0 instead of pixels it is blank and can be drawn into,
     * see `GPU.setTarget`. Sampling is nearest unless `smooth`.
     */
    public function Texture(gpu:GPU, pixels:int, width:int, height:int, smooth:Boolean = false) {
      drawable = pixels == 0;
      handle = drawable ? gpu.__createTarget(width, height, smooth) : gpu.__createTexture(pixels, width, height, smooth);
      if (handle == 0) { throw new Error("could not create a " + width + "x" + height + " texture"); }
      device = gpu;
      flipped = drawable && gpu.__flipped();
      this.width = width;
      this.height = height;
    }

    /** Frees the GPU texture. */
    public function dispose():void {
      device.__destroyTexture(handle);
      handle = 0;
    }
  }
}
