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

package cherry.gui {
  import cherry.geom.Rect;

  /** Where the next control goes inside a container or a column (internal state of the GUI). */
  public class Layout {
    public var body:Rect = new Rect();
    public var next:Rect = new Rect();
    public var nextRelative:Boolean;
    public var hasNext:Boolean;
    public var positionX:Number;
    public var positionY:Number;
    public var sizeW:Number;
    public var sizeH:Number;
    public var maxX:Number;
    public var maxY:Number;
    public var widths:Array = [0];
    public var items:int = 1;
    public var itemIndex:int;
    public var nextRow:Number;
    public var indent:Number;
  }
}
