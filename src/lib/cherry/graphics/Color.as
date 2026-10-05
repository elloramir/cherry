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

  /** RGBA color with components from 0 to 1. */
  public class Color {
    /** Red. */
    public var r:Number;
    /** Green. */
    public var g:Number;
    /** Blue. */
    public var b:Number;
    /** Alpha (opacity). */
    public var a:Number;

    public function Color(r:Number = 1, g:Number = 1, b:Number = 1, a:Number = 1) {
      this.r = r;
      this.g = g;
      this.b = b;
      this.a = a;
    }

    /** Sets the components and returns this color. */
    public function set(r:Number, g:Number, b:Number, a:Number = 1):Color {
      this.r = r;
      this.g = g;
      this.b = b;
      this.a = a;
      return this;
    }

    /** Makes it the current drawing color. */
    public function apply():void {
      GPU.color4f(r, g, b, a);
    }
  }
}
