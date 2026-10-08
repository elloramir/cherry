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
   * A 4x4 matrix of the kind graphics uses: `m` holds the sixteen values column by column, so the element of row `r` and column `c`
   * is `m[c * 4 + r]`, and a point is multiplied from the right. It starts as the identity. The transforms multiply this matrix
   * by the new one (`translate` then `rotate` turns first), and the projections replace it. Every method returns this matrix.
   */
  public class Matrix4 {
    /** The values, column by column. */
    public var m:Vector.<Number> = new <Number>[1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1];

    /** Makes this the identity. */
    public function identity():Matrix4 {
      m[0] = 1; m[1] = 0; m[2] = 0; m[3] = 0;
      m[4] = 0; m[5] = 1; m[6] = 0; m[7] = 0;
      m[8] = 0; m[9] = 0; m[10] = 1; m[11] = 0;
      m[12] = 0; m[13] = 0; m[14] = 0; m[15] = 1;
      return this;
    }

    /** Copies the values of `o`. */
    public function copy(o:Matrix4):Matrix4 {
      var b:Vector.<Number> = o.m;
      m[0] = b[0]; m[1] = b[1]; m[2] = b[2]; m[3] = b[3];
      m[4] = b[4]; m[5] = b[5]; m[6] = b[6]; m[7] = b[7];
      m[8] = b[8]; m[9] = b[9]; m[10] = b[10]; m[11] = b[11];
      m[12] = b[12]; m[13] = b[13]; m[14] = b[14]; m[15] = b[15];
      return this;
    }

    /** A copy of this matrix. */
    public function clone():Matrix4 {
      return new Matrix4().copy(this);
    }

    /** Multiplies this matrix by `o` (`o` applies first). */
    public function multiply(o:Matrix4):Matrix4 {
      var b:Vector.<Number> = o.m;
      var a0:Number = m[0];
      var a1:Number = m[1];
      var a2:Number = m[2];
      var a3:Number = m[3];
      var a4:Number = m[4];
      var a5:Number = m[5];
      var a6:Number = m[6];
      var a7:Number = m[7];
      var a8:Number = m[8];
      var a9:Number = m[9];
      var a10:Number = m[10];
      var a11:Number = m[11];
      var a12:Number = m[12];
      var a13:Number = m[13];
      var a14:Number = m[14];
      var a15:Number = m[15];
      var b0:Number = b[0];
      var b1:Number = b[1];
      var b2:Number = b[2];
      var b3:Number = b[3];
      var b4:Number = b[4];
      var b5:Number = b[5];
      var b6:Number = b[6];
      var b7:Number = b[7];
      var b8:Number = b[8];
      var b9:Number = b[9];
      var b10:Number = b[10];
      var b11:Number = b[11];
      var b12:Number = b[12];
      var b13:Number = b[13];
      var b14:Number = b[14];
      var b15:Number = b[15];
      m[0] = a0 * b0 + a4 * b1 + a8 * b2 + a12 * b3;
      m[1] = a1 * b0 + a5 * b1 + a9 * b2 + a13 * b3;
      m[2] = a2 * b0 + a6 * b1 + a10 * b2 + a14 * b3;
      m[3] = a3 * b0 + a7 * b1 + a11 * b2 + a15 * b3;
      m[4] = a0 * b4 + a4 * b5 + a8 * b6 + a12 * b7;
      m[5] = a1 * b4 + a5 * b5 + a9 * b6 + a13 * b7;
      m[6] = a2 * b4 + a6 * b5 + a10 * b6 + a14 * b7;
      m[7] = a3 * b4 + a7 * b5 + a11 * b6 + a15 * b7;
      m[8] = a0 * b8 + a4 * b9 + a8 * b10 + a12 * b11;
      m[9] = a1 * b8 + a5 * b9 + a9 * b10 + a13 * b11;
      m[10] = a2 * b8 + a6 * b9 + a10 * b10 + a14 * b11;
      m[11] = a3 * b8 + a7 * b9 + a11 * b10 + a15 * b11;
      m[12] = a0 * b12 + a4 * b13 + a8 * b14 + a12 * b15;
      m[13] = a1 * b12 + a5 * b13 + a9 * b14 + a13 * b15;
      m[14] = a2 * b12 + a6 * b13 + a10 * b14 + a14 * b15;
      m[15] = a3 * b12 + a7 * b13 + a11 * b14 + a15 * b15;
      return this;
    }

    /** Multiplies by a translation. */
    public function translate(x:Number, y:Number, z:Number = 0):Matrix4 {
      m[12] += m[0] * x + m[4] * y + m[8] * z;
      m[13] += m[1] * x + m[5] * y + m[9] * z;
      m[14] += m[2] * x + m[6] * y + m[10] * z;
      m[15] += m[3] * x + m[7] * y + m[11] * z;
      return this;
    }

    /** Multiplies by a scale. */
    public function scale(x:Number, y:Number, z:Number = 1):Matrix4 {
      m[0] *= x; m[1] *= x; m[2] *= x; m[3] *= x;
      m[4] *= y; m[5] *= y; m[6] *= y; m[7] *= y;
      m[8] *= z; m[9] *= z; m[10] *= z; m[11] *= z;
      return this;
    }

    /** Multiplies by a rotation of `angle` radians around the axis (x, y, z), counterclockwise when the axis points at the viewer. */
    public function rotate(angle:Number, x:Number = 0, y:Number = 0, z:Number = 1):Matrix4 {
      var len:Number = Math.sqrt(x * x + y * y + z * z);
      if (len == 0) { return this; }
      x /= len;
      y /= len;
      z /= len;
      var c:Number = Math.cos(angle);
      var s:Number = Math.sin(angle);
      var t:Number = 1 - c;
      var r00:Number = t * x * x + c;
      var r01:Number = t * x * y - s * z;
      var r02:Number = t * x * z + s * y;
      var r10:Number = t * x * y + s * z;
      var r11:Number = t * y * y + c;
      var r12:Number = t * y * z - s * x;
      var r20:Number = t * x * z - s * y;
      var r21:Number = t * y * z + s * x;
      var r22:Number = t * z * z + c;
      var a0:Number;
      var a1:Number;
      var a2:Number;
      a0 = m[0]; a1 = m[4]; a2 = m[8];
      m[0] = a0 * r00 + a1 * r10 + a2 * r20;
      m[4] = a0 * r01 + a1 * r11 + a2 * r21;
      m[8] = a0 * r02 + a1 * r12 + a2 * r22;
      a0 = m[1]; a1 = m[5]; a2 = m[9];
      m[1] = a0 * r00 + a1 * r10 + a2 * r20;
      m[5] = a0 * r01 + a1 * r11 + a2 * r21;
      m[9] = a0 * r02 + a1 * r12 + a2 * r22;
      a0 = m[2]; a1 = m[6]; a2 = m[10];
      m[2] = a0 * r00 + a1 * r10 + a2 * r20;
      m[6] = a0 * r01 + a1 * r11 + a2 * r21;
      m[10] = a0 * r02 + a1 * r12 + a2 * r22;
      a0 = m[3]; a1 = m[7]; a2 = m[11];
      m[3] = a0 * r00 + a1 * r10 + a2 * r20;
      m[7] = a0 * r01 + a1 * r11 + a2 * r21;
      m[11] = a0 * r02 + a1 * r12 + a2 * r22;
      return this;
    }

    /** Becomes an orthographic projection of the box between the planes. */
    public function ortho(left:Number, right:Number, bottom:Number, top:Number, near:Number, far:Number):Matrix4 {
      identity();
      m[0] = 2 / (right - left);
      m[5] = 2 / (top - bottom);
      m[10] = -2 / (far - near);
      m[12] = -(right + left) / (right - left);
      m[13] = -(top + bottom) / (top - bottom);
      m[14] = -(far + near) / (far - near);
      return this;
    }

    /** Becomes a perspective projection from a frustum; `near` and `far` are distances in front of the viewer. */
    public function frustum(left:Number, right:Number, bottom:Number, top:Number, near:Number, far:Number):Matrix4 {
      identity();
      m[0] = 2 * near / (right - left);
      m[5] = 2 * near / (top - bottom);
      m[8] = (right + left) / (right - left);
      m[9] = (top + bottom) / (top - bottom);
      m[10] = -(far + near) / (far - near);
      m[11] = -1;
      m[14] = -2 * far * near / (far - near);
      m[15] = 0;
      return this;
    }

    /** Becomes a perspective projection looking down -z; `fovY` is the vertical field of view in radians. */
    public function perspective(fovY:Number, aspect:Number, near:Number, far:Number):Matrix4 {
      var top:Number = near * Math.tan(fovY / 2);
      return frustum(-top * aspect, top * aspect, -top, top, near, far);
    }

    /** Writes the values as sixteen floats at `pointer` in linear memory, ready for a native. */
    public function store(pointer:int):void {
      mem_store_f32(pointer + 0, m[0]);
      mem_store_f32(pointer + 4, m[1]);
      mem_store_f32(pointer + 8, m[2]);
      mem_store_f32(pointer + 12, m[3]);
      mem_store_f32(pointer + 16, m[4]);
      mem_store_f32(pointer + 20, m[5]);
      mem_store_f32(pointer + 24, m[6]);
      mem_store_f32(pointer + 28, m[7]);
      mem_store_f32(pointer + 32, m[8]);
      mem_store_f32(pointer + 36, m[9]);
      mem_store_f32(pointer + 40, m[10]);
      mem_store_f32(pointer + 44, m[11]);
      mem_store_f32(pointer + 48, m[12]);
      mem_store_f32(pointer + 52, m[13]);
      mem_store_f32(pointer + 56, m[14]);
      mem_store_f32(pointer + 60, m[15]);
    }
  }
}
