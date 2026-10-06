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
  /**
   * A fragment shader written in GLSL as a function `vec4 effect(vec4 color, sampler2D tex, vec2 uv)`:
   * `color` is the vertex color, `tex` the bound texture (white when there is none) and `uv` the texture coordinate;
   * the result is the color of the pixel. Select it with `GPU.setShader`.
   *
   * `vec4 effect(vec4 color, sampler2D tex, vec2 uv) { float g = dot(texture(tex, uv).rgb, vec3(0.3, 0.6, 0.1)); return vec4(g, g, g, 1.0) * color; }`
   */
  public class Shader {
    private var device:GPU;
    internal var handle:int;

    /** Compiles `effect`; throws an Error (and the driver log goes to the error output) when it does not compile. */
    public function Shader(gpu:GPU, effect:String) {
      handle = gpu.__createShader(effect);
      if (handle == 0) { throw new Error("the shader does not compile"); }
      device = gpu;
    }

    /** Frees the shader. */
    public function dispose():void {
      device.__destroyShader(handle);
      handle = 0;
    }
  }
}
