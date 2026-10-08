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
  /** Axis-aligned rectangle. */
  public class Rect {
    /** Left edge. */
    public var x:Number;
    /** Top edge. */
    public var y:Number;
    /** Width. */
    public var width:Number;
    /** Height. */
    public var height:Number;

    public function Rect(x:Number = 0, y:Number = 0, width:Number = 0, height:Number = 0) {
      this.x = x;
      this.y = y;
      this.width = width;
      this.height = height;
    }

    /** The x of the right edge. */
    public function get right():Number {
      return x + width;
    }

    /** The y of the bottom edge. */
    public function get bottom():Number {
      return y + height;
    }

    /** True when the point (px, py) is inside. */
    public function contains(px:Number, py:Number):Boolean {
      return px >= x && px < x + width && py >= y && py < y + height;
    }

    /** True when the rectangles overlap. */
    public function intersects(o:Rect):Boolean {
      return !(o.x >= x + width || o.x + o.width <= x ||
               o.y >= y + height || o.y + o.height <= y);
    }
  }
}
