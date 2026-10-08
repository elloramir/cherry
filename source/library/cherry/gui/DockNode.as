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
  import cherry.math.Rect;

  /** A region of the dockspace of a `GUI`: a split in two (`first` and `second`), or a leaf whose windows are tabs. */
  public class DockNode {
    /** Identifies the node (used for the ids of its controls). */
    public var id:int;
    /** The halves of a split; null in a leaf. */
    public var first:DockNode;
    public var second:DockNode;
    /** True when `first` is left of `second`, false when it is above. */
    public var columns:Boolean;
    /** The share of the split that `first` takes, from 0 to 1. */
    public var ratio:Number = 0.5;
    /** Where the node was in the last frame. */
    public var rect:Rect = new Rect();
    /** The ids of the windows of a leaf, one per tab. */
    public var windows:Array = [];
    /** The id of the window whose tab is open. */
    public var active:int;

    /** True when the node holds windows instead of a split. */
    public function get isLeaf():Boolean { return first == null; }
  }
}
