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
  import cherry.system.Window;

  /**
   * A place to draw to that is not the window: a texture with a framebuffer behind it, and a depth buffer when asked. Select it with
   * `Batcher.setFrameBuffer` (or `FrameBuffer.bind` for what is drawn with `OpenGL`), draw, and draw its `texture` like any other.
   *
   * <pre>
   * var picture:FrameBuffer = new FrameBuffer(240, 135);
   * batcher.setFrameBuffer(picture);
   * batcher.render();
   * batcher.setFrameBuffer(null);
   * batcher.texture(picture.texture, 0, 0, 4);
   * </pre>
   */
  public class FrameBuffer {
    private static var current:FrameBuffer;

    /** The color it draws into; sample it with the v coordinate inverted (`Texture.flipped`, which `Batcher` knows). */
    public var texture:Texture;
    /** The name of the framebuffer in OpenGL. */
    public var id:int;
    /** The name of the depth buffer, or 0. */
    public var depth:int;

    /** Makes it: nearest sampling unless `smooth`, and a depth buffer when `withDepth`. Needs the window (the init event on). Throws an Error when the driver refuses. */
    public function FrameBuffer(width:int, height:int, smooth:Boolean = false, withDepth:Boolean = false) {
      texture = new Texture(0, width, height, smooth);
      texture.flipped = true;
      id = OpenGL.genFramebuffer();
      OpenGL.bindFramebuffer(OpenGL.FRAMEBUFFER, id);
      OpenGL.framebufferTexture2D(OpenGL.FRAMEBUFFER, OpenGL.COLOR_ATTACHMENT0, OpenGL.TEXTURE_2D, texture.id, 0);
      if (withDepth) {
        depth = OpenGL.genRenderbuffer();
        OpenGL.bindRenderbuffer(OpenGL.RENDERBUFFER, depth);
        OpenGL.renderbufferStorage(OpenGL.RENDERBUFFER, OpenGL.DEPTH_COMPONENT16, width, height);
        OpenGL.framebufferRenderbuffer(OpenGL.FRAMEBUFFER, OpenGL.DEPTH_ATTACHMENT, OpenGL.RENDERBUFFER, depth);
      }
      var status:int = OpenGL.checkFramebufferStatus(OpenGL.FRAMEBUFFER);
      OpenGL.bindFramebuffer(OpenGL.FRAMEBUFFER, current == null ? 0 : current.id);
      if (status != OpenGL.FRAMEBUFFER_COMPLETE) {
        dispose();
        throw new Error("could not create a " + width + "x" + height + " frame buffer");
      }
    }

    /** The frame buffer being drawn into, or null for the window. */
    public static function get bound():FrameBuffer { return current; }

    /** Draws the following into a frame buffer (null for the window), with the viewport over all of it, and ends the scissor. */
    public static function bind(fb:FrameBuffer):void {
      if (fb != null && fb.id == 0) { throw new Error("the frame buffer was disposed"); }
      current = fb;
      OpenGL.bindFramebuffer(OpenGL.FRAMEBUFFER, fb == null ? 0 : fb.id);
      OpenGL.viewport(0, 0, currentWidth(), currentHeight());
      OpenGL.disable(OpenGL.SCISSOR_TEST);
    }

    /** Width in pixels of what is drawn into: the frame buffer, or the window. */
    public static function currentWidth():int { return current == null ? Window.width() : current.width; }
    /** Height in pixels of what is drawn into: the frame buffer, or the window. */
    public static function currentHeight():int { return current == null ? Window.height() : current.height; }

    /** Clears what is drawn into (and its depth) with a color, discarding what was drawn before. The scissor does not apply. */
    public static function clear(c:Color):void {
      OpenGL.disable(OpenGL.SCISSOR_TEST);
      OpenGL.depthMask(1);
      OpenGL.clearColor(c.r, c.g, c.b, c.a);
      OpenGL.clearDepthf(1);
      OpenGL.clear(OpenGL.COLOR_BUFFER_BIT | OpenGL.DEPTH_BUFFER_BIT);
    }

    /** Width in pixels. */
    public function get width():int { return texture.width; }
    /** Height in pixels. */
    public function get height():int { return texture.height; }

    /** Frees it, and its texture. */
    public function dispose():void {
      if (current == this) { bind(null); }
      if (id != 0) { OpenGL.deleteFramebuffer(id); }
      if (depth != 0) { OpenGL.deleteRenderbuffer(depth); }
      id = 0;
      depth = 0;
      texture.dispose();
    }
  }
}
