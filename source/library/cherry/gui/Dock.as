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

  /** The tree of splits and tabs that a `GUI` docks its windows into (internal state of the GUI). */
  public class Dock {
    /** The node that fills the dockspace; null until something is docked. */
    public var root:DockNode;
    private var count:int;

    /** A new leaf, not in the tree. */
    public function create():DockNode {
      var n:DockNode = new DockNode();
      count += 1;
      n.id = count;
      return n;
    }

    /** The leaf that holds the window `id`, or null. */
    public function find(id:int):DockNode {
      return search(root, id);
    }

    /** The split that has `n` as a half, or null. */
    public function parentOf(n:DockNode):DockNode {
      return parent(root, n);
    }

    /** True when `n` is in the tree. */
    public function has(n:DockNode):Boolean {
      return n != null && (n == root || parentOf(n) != null);
    }

    /** The first leaf with no window, or null. */
    public function hole():DockNode {
      return empty(root);
    }

    /** The ids of every docked window. */
    public function ids():Array {
      var out:Array = [];
      collect(root, out);
      return out;
    }

    /** The leaf under the point, or null. */
    public function leafAt(x:Number, y:Number):DockNode {
      return pick(root, x, y);
    }

    /**
     * Splits the space of `n` and returns a new empty leaf on `side` (`GUI.DOCK_LEFT`, `DOCK_RIGHT`, `DOCK_TOP` or `DOCK_BOTTOM`) that takes
     * `ratio` of it. `n` keeps what it held and stays valid, as a leaf or as the whole region when it is a split.
     */
    public function split(n:DockNode, side:int, ratio:Number):DockNode {
      if (!has(n)) { throw new Error("the node is not in the dock"); }
      var p:DockNode = parentOf(n);
      var fresh:DockNode = create();
      var s:DockNode = create();
      var before:Boolean = side == GUI.DOCK_LEFT || side == GUI.DOCK_TOP;
      s.columns = side == GUI.DOCK_LEFT || side == GUI.DOCK_RIGHT;
      s.first = before ? fresh : n;
      s.second = before ? n : fresh;
      s.ratio = before ? ratio : 1 - ratio;
      replace(p, n, s);
      return fresh;
    }

    /** Adds the window `id` to the leaf `n` as a tab (taking it from the leaf it was in). The first tab of a leaf is the open one. */
    public function add(n:DockNode, id:int):void {
      if (!has(n) || !n.isLeaf) { throw new Error("a window goes in a leaf of the dock"); }
      if (n.windows.indexOf(id) >= 0) { return; }
      remove(id);
      n.windows.push(id);
      if (n.windows.length == 1) { n.active = id; }
    }

    /** Takes the window `id` out of its leaf; a leaf left empty goes away (the root stays). */
    public function remove(id:int):void {
      var n:DockNode = find(id);
      if (n == null) { return; }
      n.windows.splice(n.windows.indexOf(id), 1);
      if (n.active == id) { n.active = n.windows.length > 0 ? int(n.windows[0]) : 0; }
      if (n.windows.length > 0 || n == root) { return; }
      var p:DockNode = parentOf(n);
      replace(parentOf(p), p, n == p.first ? p.second : p.first);
    }

    /** Fits the tree in `area`, `gap` between the halves of a split, each half at least `min` wide when there is room. */
    public function layout(area:Rect, gap:Number, min:Number):void {
      place(root, new Rect(area.x, area.y, area.width, area.height), gap, min);
    }

    /** The gap between the halves of the split `n`. */
    public function gap(n:DockNode, size:Number):Rect {
      var a:Rect = n.first.rect;
      var r:Rect = n.rect;
      return n.columns ? new Rect(a.x + a.width, r.y, size, r.height) : new Rect(r.x, a.y + a.height, r.width, size);
    }

    private function empty(n:DockNode):DockNode {
      if (n == null) { return null; }
      if (n.isLeaf) { return n.windows.length == 0 ? n : null; }
      var f:DockNode = empty(n.first);
      return f != null ? f : empty(n.second);
    }

    private function replace(p:DockNode, from:DockNode, to:DockNode):void {
      if (p == null) { root = to; }
      else if (p.first == from) { p.first = to; }
      else { p.second = to; }
    }

    private function search(n:DockNode, id:int):DockNode {
      if (n == null) { return null; }
      if (n.isLeaf) { return n.windows.indexOf(id) >= 0 ? n : null; }
      var f:DockNode = search(n.first, id);
      return f != null ? f : search(n.second, id);
    }

    private function parent(n:DockNode, of:DockNode):DockNode {
      if (n == null || n.isLeaf) { return null; }
      if (n.first == of || n.second == of) { return n; }
      var p:DockNode = parent(n.first, of);
      return p != null ? p : parent(n.second, of);
    }

    private function collect(n:DockNode, out:Array):void {
      if (n == null) { return; }
      if (!n.isLeaf) {
        collect(n.first, out);
        collect(n.second, out);
        return;
      }
      var i:int = 0;
      while (i < n.windows.length) {
        out.push(n.windows[i]);
        i += 1;
      }
    }

    private function pick(n:DockNode, x:Number, y:Number):DockNode {
      if (n == null || !n.rect.contains(x, y)) { return null; }
      if (n.isLeaf) { return n; }
      var f:DockNode = pick(n.first, x, y);
      return f != null ? f : pick(n.second, x, y);
    }

    private function place(n:DockNode, r:Rect, gap:Number, min:Number):void {
      if (n == null) { return; }
      n.rect = r;
      if (n.isLeaf) {
        if (n.windows.length > 0 && n.windows.indexOf(n.active) < 0) { n.active = int(n.windows[0]); }
        return;
      }
      var span:Number = Math.max((n.columns ? r.width : r.height) - gap, 1);
      var low:Number = Math.min(min / span, 0.5);
      var a:Number = Math.round(span * Math.max(low, Math.min(1 - low, n.ratio)));
      if (n.columns) {
        place(n.first, new Rect(r.x, r.y, a, r.height), gap, min);
        place(n.second, new Rect(r.x + a + gap, r.y, span - a, r.height), gap, min);
      } else {
        place(n.first, new Rect(r.x, r.y, r.width, a), gap, min);
        place(n.second, new Rect(r.x, r.y + a + gap, r.width, span - a), gap, min);
      }
    }
  }
}
