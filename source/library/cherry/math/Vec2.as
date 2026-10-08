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
  /** Two-dimensional vector. Operations return new vectors. */
  public class Vec2 {
    /** Horizontal component. */
    public var x:Number;
    /** Vertical component. */
    public var y:Number;

    public function Vec2(x:Number = 0, y:Number = 0) {
      this.x = x;
      this.y = y;
    }

    /** Sets both components and returns this vector. */
    public function set(x:Number, y:Number):Vec2 {
      this.x = x;
      this.y = y;
      return this;
    }

    /** A copy of this vector. */
    public function clone():Vec2 {
      return new Vec2(x, y);
    }

    /** Sum of this vector and `o`. */
    public function add(o:Vec2):Vec2 {
      return new Vec2(x + o.x, y + o.y);
    }

    /** Difference between this vector and `o`. */
    public function sub(o:Vec2):Vec2 {
      return new Vec2(x - o.x, y - o.y);
    }

    /** This vector multiplied by `s`. */
    public function scale(s:Number):Vec2 {
      return new Vec2(x * s, y * s);
    }

    /** Dot product with `o`. */
    public function dot(o:Vec2):Number {
      return x * o.x + y * o.y;
    }

    /** Length of the vector. */
    public function get length():Number {
      return Math.sqrt(x * x + y * y);
    }

    /** Distance to the point `o`. */
    public function distance(o:Vec2):Number {
      var dx:Number = x - o.x;
      var dy:Number = y - o.y;
      return Math.sqrt(dx * dx + dy * dy);
    }

    /** Unit vector with the same direction (zero stays zero). */
    public function normalize():Vec2 {
      var len:Number = length;
      if (len == 0) { return new Vec2(0, 0); }
      return new Vec2(x / len, y / len);
    }

    /** "(x, y)" */
    public function toString():String {
      return "(" + x + ", " + y + ")";
    }
  }
}
