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

package cherry.math {
  /**
   * A 2D transform: a point (x, y) goes to (`a * x + c * y + tx`, `b * x + d * y + ty`). It starts as the identity. The transforms
   * multiply this matrix by the new one, so what comes last in the code applies first to a point (`translate` then `rotate` turns
   * around the new origin). Every method returns this matrix, except the ones that read it.
   */
  public class Matrix {
    public var a:Number = 1;
    public var b:Number = 0;
    public var c:Number = 0;
    public var d:Number = 1;
    public var tx:Number = 0;
    public var ty:Number = 0;

    public function Matrix(a:Number = 1, b:Number = 0, c:Number = 0, d:Number = 1, tx:Number = 0, ty:Number = 0) {
      this.a = a;
      this.b = b;
      this.c = c;
      this.d = d;
      this.tx = tx;
      this.ty = ty;
    }

    /** Makes this the identity. */
    public function identity():Matrix {
      a = 1;
      b = 0;
      c = 0;
      d = 1;
      tx = 0;
      ty = 0;
      return this;
    }

    /** Copies the values of `o`. */
    public function copy(o:Matrix):Matrix {
      a = o.a;
      b = o.b;
      c = o.c;
      d = o.d;
      tx = o.tx;
      ty = o.ty;
      return this;
    }

    /** A copy of this matrix. */
    public function clone():Matrix {
      return new Matrix(a, b, c, d, tx, ty);
    }

    /** Multiplies this matrix by `o` (`o` applies first). */
    public function multiply(o:Matrix):Matrix {
      var na:Number = a * o.a + c * o.b;
      var nb:Number = b * o.a + d * o.b;
      var nc:Number = a * o.c + c * o.d;
      var nd:Number = b * o.c + d * o.d;
      var ntx:Number = a * o.tx + c * o.ty + tx;
      var nty:Number = b * o.tx + d * o.ty + ty;
      a = na;
      b = nb;
      c = nc;
      d = nd;
      tx = ntx;
      ty = nty;
      return this;
    }

    /** Multiplies by a translation. */
    public function translate(x:Number, y:Number):Matrix {
      tx += a * x + c * y;
      ty += b * x + d * y;
      return this;
    }

    /** Multiplies by a rotation of `angle` radians (clockwise on a screen whose y grows downward). */
    public function rotate(angle:Number):Matrix {
      var cos:Number = Math.cos(angle);
      var sin:Number = Math.sin(angle);
      var na:Number = a * cos + c * sin;
      var nb:Number = b * cos + d * sin;
      c = c * cos - a * sin;
      d = d * cos - b * sin;
      a = na;
      b = nb;
      return this;
    }

    /** Multiplies by a scale. */
    public function scale(x:Number, y:Number):Matrix {
      a *= x;
      b *= x;
      c *= y;
      d *= y;
      return this;
    }

    /** The x of the point (x, y) after the transform. */
    public function transformX(x:Number, y:Number):Number {
      return a * x + c * y + tx;
    }

    /** The y of the point (x, y) after the transform. */
    public function transformY(x:Number, y:Number):Number {
      return b * x + d * y + ty;
    }
  }
}
