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
  import cherry.gpu.GPU;

  /** Image stored on the GPU. */
  public class Texture {
    /** GPU handle of the texture. */
    public var id:int;
    /** Width in pixels. */
    public var width:int;
    /** Height in pixels. */
    public var height:int;

    /** Uploads RGBA pixels (`pixels` is a pointer into linear memory). */
    public function Texture(pixels:int, width:int, height:int) {
      this.id = GPU.loadTexture(pixels, width, height);
      this.width = width;
      this.height = height;
    }

    /** Frees the GPU texture. */
    public function dispose():void {
      GPU.unloadTexture(id);
      id = 0;
    }
  }
}
