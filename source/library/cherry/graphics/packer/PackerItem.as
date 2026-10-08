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

package cherry.graphics.packer {
  /** A rectangle handed to a Packer, and where it ended up. */
  public class PackerItem {
    /** Position in the bin; valid when `placed`. */
    public var x:int;
    public var y:int;
    /** Size in the bin: the requested size, swapped when `rotated`. */
    public var width:int;
    public var height:int;
    /** The size that was requested. */
    public var sourceWidth:int;
    public var sourceHeight:int;
    /** Whatever the caller wants to know the rectangle by: a name, an image, an index. */
    public var tag:*;
    /** True when the packer turned the rectangle a quarter turn to make it fit. */
    public var rotated:Boolean;
    /** False until pack() finds room for it. */
    public var placed:Boolean;

    public function PackerItem(width:int, height:int, tag:* = null) {
      this.sourceWidth = width;
      this.sourceHeight = height;
      this.width = width;
      this.height = height;
      this.tag = tag;
    }

    /** Right edge (exclusive). */
    public function get right():int { return x + width; }

    /** Bottom edge (exclusive). */
    public function get bottom():int { return y + height; }
  }
}
