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
    private var current:Texture;

    /** Throws an Error when `window` is not open yet. */
    public function GPU(window:Window) {
      if (window == null || !window.isOpen) { throw new Error("the window is not open yet: create the GPU in onInit"); }
      owner = window;
    }

    /** The window this device draws to. */
    public function get window():Window { return owner; }

    /** Clears the frame (and the depth buffer) with a color, discarding what was drawn before. */
    public native function clear(r:Number, g:Number, b:Number, a:Number):void;

    /** Starts a primitive; follow with vertex calls and end(). */
    public native function begin(mode:int):void;
    /** Ends the current primitive. */
    public native function end():void;
    /** Adds a 2D vertex. */
    public native function vertex2f(x:Number, y:Number):void;
    /** Adds a 3D vertex. */
    public native function vertex3f(x:Number, y:Number, z:Number):void;
    /** Sets the current color (opaque). */
    public native function color3f(r:Number, g:Number, b:Number):void;
    /** Sets the current color. */
    public native function color4f(r:Number, g:Number, b:Number, a:Number):void;
    /** Sets the current color from 0-255 components. */
    public native function color4ub(r:int, g:int, b:int, a:int):void;
    /** Sets the current texture coordinate. */
    public native function texCoord2f(x:Number, y:Number):void;

    /** Selects the matrix stack (MODELVIEW, PROJECTION, TEXTURE_MATRIX). */
    public native function matrixMode(mode:int):void;
    /** Resets the current matrix. */
    public native function loadIdentity():void;
    /** Saves the current matrix. */
    public native function pushMatrix():void;
    /** Restores the saved matrix. */
    public native function popMatrix():void;
    /** Multiplies the current matrix by a translation. */
    public native function translatef(x:Number, y:Number, z:Number):void;
    /** Multiplies the current matrix by a rotation of `angle` degrees around (x, y, z). */
    public native function rotatef(angle:Number, x:Number, y:Number, z:Number):void;
    /** Multiplies the current matrix by a scale. */
    public native function scalef(x:Number, y:Number, z:Number):void;
    /** Orthographic projection. */
    public native function ortho(left:Number, right:Number, bottom:Number, top:Number, near:Number, far:Number):void;
    /** Perspective projection (`fovY` in radians). */
    public native function perspective(fovY:Number, aspect:Number, near:Number, far:Number):void;
    /** Perspective projection from a frustum. */
    public native function frustum(left:Number, right:Number, bottom:Number, top:Number, near:Number, far:Number):void;
    /** Sets the viewport rectangle in pixels (origin at the top-left). */
    public native function viewport(x:int, y:int, w:int, h:int):void;
    /** Sets the scissor rectangle in pixels (origin at the top-left). */
    public native function scissor(x:int, y:int, w:int, h:int):void;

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
      __setTarget(texture == null ? 0 : texture.handle);
    }

    /** Textures the following primitives with `texture`; null draws untextured. */
    public function setTexture(texture:Texture):void { __bindTexture(texture == null ? 0 : texture.handle); }
    /** Runs the following primitives through `shader`; null goes back to the default one. */
    public function setShader(shader:Shader):void { __useShader(shader == null ? 0 : shader.handle); }
    /** Selects how the following primitives are mixed into the frame (BLEND_*). */
    public function setBlend(mode:int):void { __setBlend(mode); }
    /** Turns the depth test on or off. */
    public function setDepthTest(on:Boolean):void { __setDepth(on); }

    internal native function __createTexture(pixels:int, width:int, height:int, smooth:Boolean):int;
    internal native function __createTarget(width:int, height:int, smooth:Boolean):int;
    internal native function __destroyTexture(handle:int):void;
    internal native function __createShader(effect:String):int;
    internal native function __destroyShader(handle:int):void;
    private native function __bindTexture(handle:int):void;
    private native function __setTarget(handle:int):void;
    internal native function __flipped():Boolean;
    private native function __useShader(handle:int):void;
    private native function __setBlend(mode:int):void;
    private native function __setDepth(on:Boolean):void;
  }
}
