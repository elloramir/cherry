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
  import cherry.system.Window;

  /**
   * The graphics device of an open window: immediate-mode vertices, matrices and render state.
   * Create it once the window is open (in `onInit`) and hand it to whatever draws:
   * `new Renderer2D(gpu)`, `new Texture(gpu, ...)`, `new Shader(gpu, ...)`.
   * The render state (blend mode, depth test, shader, color, matrices) starts every frame at its defaults.
   */
  public class GPU {
    /** Primitive mode: points. */
    public static const POINTS:int = 0;
    /** Primitive mode: lines (2 vertices each). */
    public static const LINES:int = 1;
    /** Primitive mode: triangles (3 vertices each). */
    public static const TRIANGLES:int = 2;
    /** Primitive mode: quads (4 vertices each). */
    public static const QUADS:int = 3;

    /** Matrix stack: model-view. */
    public static const MODELVIEW:int = 0;
    /** Matrix stack: projection. */
    public static const PROJECTION:int = 1;
    /** Matrix stack: texture. */
    public static const TEXTURE_MATRIX:int = 2;

    /** Blend mode: the source replaces the destination. */
    public static const BLEND_NONE:int = 0;
    /** Blend mode: the source is mixed in by its alpha (the default). */
    public static const BLEND_ALPHA:int = 1;
    /** Blend mode: the source, scaled by its alpha, is added to the destination. */
    public static const BLEND_ADD:int = 2;
    /** Blend mode: the source is multiplied with the destination. */
    public static const BLEND_MULTIPLY:int = 3;

    private var owner:Window;
    private var id:int;
    private var current:Texture;

    /** Throws an Error when `window` is not open yet. */
    public function GPU(window:Window) {
      if (window == null || !window.isOpen) { throw new Error("the window is not open yet: create the GPU in onInit"); }
      owner = window;
      id = window.handle;
    }

    /** The window this device draws to. */
    public function get window():Window { return owner; }

    /** Clears the frame (and the depth buffer) with a color, discarding what was drawn before. */
    public function clear(r:Number, g:Number, b:Number, a:Number):void { gpu_clear(id, r, g, b, a); }

    /** Starts a primitive; follow with vertex calls and end(). */
    public function begin(mode:int):void { gpu_begin(id, mode); }
    /** Ends the current primitive. */
    public function end():void { gpu_end(id); }
    /** Adds a 2D vertex. */
    public function vertex2f(x:Number, y:Number):void { gpu_vertex2f(id, x, y); }
    /** Adds a 3D vertex. */
    public function vertex3f(x:Number, y:Number, z:Number):void { gpu_vertex3f(id, x, y, z); }
    /** Sets the current color (opaque). */
    public function color3f(r:Number, g:Number, b:Number):void { gpu_color3f(id, r, g, b); }
    /** Sets the current color. */
    public function color4f(r:Number, g:Number, b:Number, a:Number):void { gpu_color4f(id, r, g, b, a); }
    /** Sets the current color from 0-255 components. */
    public function color4ub(r:int, g:int, b:int, a:int):void { gpu_color4ub(id, r, g, b, a); }
    /** Sets the current texture coordinate. */
    public function texCoord2f(x:Number, y:Number):void { gpu_texCoord2f(id, x, y); }

    /** Selects the matrix stack (MODELVIEW, PROJECTION, TEXTURE_MATRIX). */
    public function matrixMode(mode:int):void { gpu_matrixMode(id, mode); }
    /** Resets the current matrix. */
    public function loadIdentity():void { gpu_loadIdentity(id); }
    /** Saves the current matrix. */
    public function pushMatrix():void { gpu_pushMatrix(id); }
    /** Restores the saved matrix. */
    public function popMatrix():void { gpu_popMatrix(id); }
    /** Multiplies the current matrix by a translation. */
    public function translatef(x:Number, y:Number, z:Number):void { gpu_translatef(id, x, y, z); }
    /** Multiplies the current matrix by a rotation of `angle` degrees around (x, y, z). */
    public function rotatef(angle:Number, x:Number, y:Number, z:Number):void { gpu_rotatef(id, angle, x, y, z); }
    /** Multiplies the current matrix by a scale. */
    public function scalef(x:Number, y:Number, z:Number):void { gpu_scalef(id, x, y, z); }
    /** Orthographic projection. */
    public function ortho(left:Number, right:Number, bottom:Number, top:Number, near:Number, far:Number):void { gpu_ortho(id, left, right, bottom, top, near, far); }
    /** Perspective projection (`fovY` in radians). */
    public function perspective(fovY:Number, aspect:Number, near:Number, far:Number):void { gpu_perspective(id, fovY, aspect, near, far); }
    /** Perspective projection from a frustum. */
    public function frustum(left:Number, right:Number, bottom:Number, top:Number, near:Number, far:Number):void { gpu_frustum(id, left, right, bottom, top, near, far); }
    /** Sets the viewport rectangle in pixels (origin at the top-left). */
    public function viewport(x:int, y:int, w:int, h:int):void { gpu_viewport(id, x, y, w, h); }
    /** Sets the scissor rectangle in pixels (origin at the top-left). */
    public function scissor(x:int, y:int, w:int, h:int):void { gpu_scissor(id, x, y, w, h); }

    /** The texture being drawn into, or null for the window. */
    public function get target():Texture { return current; }

    /**
     * Draws the following primitives into `texture` (a `RenderTarget`, or a `Texture` made with 0 pixels); null goes back to the window.
     * Each target keeps its own matrices and render state, which start at their defaults every time it is selected, and
     * what it shows to the window is what it held when it was last deselected.
     */
    public function setTarget(texture:Texture):void {
      if (texture != null && !texture.drawable) { throw new Error("the texture is not a render target"); }
      current = texture;
      gpu_setTarget(id, texture == null ? 0 : texture.handle);
    }

    /** Textures the following primitives with `texture`; null draws untextured. */
    public function setTexture(texture:Texture):void { gpu_bindTexture(id, texture == null ? 0 : texture.handle); }
    /** Runs the following primitives through `shader`; null goes back to the default one. */
    public function setShader(shader:Shader):void { gpu_useShader(id, shader == null ? 0 : shader.handle); }
    /** Selects how the following primitives are mixed into the frame (BLEND_*). */
    public function setBlend(mode:int):void { gpu_setBlend(id, mode); }
    /** Turns the depth test on or off. */
    public function setDepthTest(on:Boolean):void { gpu_setDepth(id, on); }

    internal function __createTexture(pixels:int, width:int, height:int, smooth:Boolean):int { return gpu_createTexture(id, pixels, width, height, smooth); }
    internal function __createTarget(width:int, height:int, smooth:Boolean):int { return gpu_createTarget(id, width, height, smooth); }
    internal function __destroyTexture(handle:int):void { gpu_destroyTexture(id, handle); }
    internal function __createShader(effect:String):int { return gpu_createShader(id, effect); }
    internal function __destroyShader(handle:int):void { gpu_destroyShader(id, handle); }
    internal function __flipped():Boolean { return gpu_flipped(id); }

    private static native function gpu_clear(id:int, r:Number, g:Number, b:Number, a:Number):void;
    private static native function gpu_begin(id:int, mode:int):void;
    private static native function gpu_end(id:int):void;
    private static native function gpu_vertex2f(id:int, x:Number, y:Number):void;
    private static native function gpu_vertex3f(id:int, x:Number, y:Number, z:Number):void;
    private static native function gpu_color3f(id:int, r:Number, g:Number, b:Number):void;
    private static native function gpu_color4f(id:int, r:Number, g:Number, b:Number, a:Number):void;
    private static native function gpu_color4ub(id:int, r:int, g:int, b:int, a:int):void;
    private static native function gpu_texCoord2f(id:int, x:Number, y:Number):void;
    private static native function gpu_matrixMode(id:int, mode:int):void;
    private static native function gpu_loadIdentity(id:int):void;
    private static native function gpu_pushMatrix(id:int):void;
    private static native function gpu_popMatrix(id:int):void;
    private static native function gpu_translatef(id:int, x:Number, y:Number, z:Number):void;
    private static native function gpu_rotatef(id:int, angle:Number, x:Number, y:Number, z:Number):void;
    private static native function gpu_scalef(id:int, x:Number, y:Number, z:Number):void;
    private static native function gpu_ortho(id:int, left:Number, right:Number, bottom:Number, top:Number, near:Number, far:Number):void;
    private static native function gpu_perspective(id:int, fovY:Number, aspect:Number, near:Number, far:Number):void;
    private static native function gpu_frustum(id:int, left:Number, right:Number, bottom:Number, top:Number, near:Number, far:Number):void;
    private static native function gpu_viewport(id:int, x:int, y:int, w:int, h:int):void;
    private static native function gpu_scissor(id:int, x:int, y:int, w:int, h:int):void;
    private static native function gpu_createTexture(id:int, pixels:int, width:int, height:int, smooth:Boolean):int;
    private static native function gpu_createTarget(id:int, width:int, height:int, smooth:Boolean):int;
    private static native function gpu_destroyTexture(id:int, handle:int):void;
    private static native function gpu_createShader(id:int, effect:String):int;
    private static native function gpu_destroyShader(id:int, handle:int):void;
    private static native function gpu_bindTexture(id:int, handle:int):void;
    private static native function gpu_setTarget(id:int, handle:int):void;
    private static native function gpu_flipped(id:int):Boolean;
    private static native function gpu_useShader(id:int, handle:int):void;
    private static native function gpu_setBlend(id:int, mode:int):void;
    private static native function gpu_setDepth(id:int, on:Boolean):void;
  }
}
