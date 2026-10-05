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

package cherry.gpu {
  /** Thin layer over the renderer: immediate-mode vertices, matrices, textures and state. Prefer Draw for common shapes. */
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

    /** Starts a primitive; follow with vertex calls and end(). */
    public static native function begin(mode:int):void;
    /** Ends the current primitive. */
    public static native function end():void;
    /** Adds a 2D vertex. */
    public static native function vertex2f(x:Number, y:Number):void;
    /** Adds a 3D vertex. */
    public static native function vertex3f(x:Number, y:Number, z:Number):void;
    /** Sets the current color (opaque). */
    public static native function color3f(r:Number, g:Number, b:Number):void;
    /** Sets the current color. */
    public static native function color4f(r:Number, g:Number, b:Number, a:Number):void;
    /** Sets the current color from 0-255 components. */
    public static native function color4ub(r:int, g:int, b:int, a:int):void;
    /** Sets the current texture coordinate. */
    public static native function texCoord2f(x:Number, y:Number):void;
    /** Sets the current normal. */
    public static native function normal3f(x:Number, y:Number, z:Number):void;

    /** Selects the matrix stack (MODELVIEW, PROJECTION, TEXTURE_MATRIX). */
    public static native function matrixMode(mode:int):void;
    /** Resets the current matrix. */
    public static native function loadIdentity():void;
    /** Saves the current matrix. */
    public static native function pushMatrix():void;
    /** Restores the saved matrix. */
    public static native function popMatrix():void;
    /** Multiplies the current matrix by a translation. */
    public static native function translatef(x:Number, y:Number, z:Number):void;
    /** Multiplies the current matrix by a rotation of `angle` degrees around (x, y, z). */
    public static native function rotatef(angle:Number, x:Number, y:Number, z:Number):void;
    /** Multiplies the current matrix by a scale. */
    public static native function scalef(x:Number, y:Number, z:Number):void;
    /** Orthographic projection. */
    public static native function ortho(left:Number, right:Number, bottom:Number, top:Number, near:Number, far:Number):void;
    /** Perspective projection (`fovY` in radians). */
    public static native function perspective(fovY:Number, aspect:Number, near:Number, far:Number):void;
    /** Perspective projection from a frustum. */
    public static native function frustum(left:Number, right:Number, bottom:Number, top:Number, near:Number, far:Number):void;
    /** Sets the viewport rectangle in pixels. */
    public static native function viewport(x:int, y:int, w:int, h:int):void;
    /** Sets the scissor rectangle in pixels. */
    public static native function scissor(x:int, y:int, w:int, h:int):void;

    /** Binds a texture (0 for none). */
    public static native function setTexture(id:int):void;
    /** Stops texturing. */
    public static native function disableTexture():void;
    /** Uploads RGBA pixels and returns the texture id. */
    public static native function loadTexture(ptr:int, width:int, height:int):int;
    /** Replaces the pixels of a texture. */
    public static native function updateTexture(id:int, ptr:int, width:int, height:int):void;
    /** Frees a texture. */
    public static native function unloadTexture(id:int):void;
    /** Turns the depth test on. */
    public static native function enableDepthTest():void;
    /** Turns the depth test off. */
    public static native function disableDepthTest():void;
    /** Selects the blend mode. */
    public static native function setBlendMode(mode:int):void;
    /** Sets the color used by clear(). */
    public static native function clearColor(r:Number, g:Number, b:Number, a:Number):void;
    /** Clears the frame with the clear color. */
    public static native function clear():void;
    /** Flushes everything drawn so far to the screen. */
    public static native function draw():void;
  }
}
