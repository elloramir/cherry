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
  /** A free area of the bin (internal to Packer). */
  internal class PackerFree {
    public var x:int;
    public var y:int;
    public var w:int;
    public var h:int;

    public function PackerFree(x:int, y:int, w:int, h:int) {
      this.x = x;
      this.y = y;
      this.w = w;
      this.h = h;
    }
  }

  /**
   * Packs rectangles into a bin with the MaxRects algorithm (best short side fit). It only deals with
   * positions and sizes: build a sprite sheet by copying each image to the position of its item.
   *
   * <pre>
   * var packer:Packer = new Packer();
   * packer.padding = 1;
   * packer.add(32, 48, "hero");
   * packer.add(16, 16, "coin");
   * if (!packer.pack()) { throw new Error("sheet too big"); }
   * // packer.width x packer.height is the size of the sheet, packer.items hold the positions
   * </pre>
   */
  public class Packer {
    /** The largest bin pack() may grow to. */
    public var maxWidth:int = 4096;
    public var maxHeight:int = 4096;
    /** Empty space kept between rectangles (and between them and the bin's far edges). */
    public var padding:int;
    /** Allow turning rectangles a quarter turn when it makes them fit better. */
    public var allowRotation:Boolean;
    /** Make the size of the bin a power of two. */
    public var powerOfTwo:Boolean;
    /** Size of the bin after pack(): the smallest that holds every placed rectangle. */
    public var width:int;
    public var height:int;
    /** Every rectangle, in the order they were added. */
    public var items:Array = [];

    private var free:Array = [];

    /** Adds a rectangle to pack; the returned item is filled in by pack(). */
    public function add(width:int, height:int, tag:* = null):PackerItem {
      if (width < 0 || height < 0) { throw new ArgumentError("negative size " + width + "x" + height); }
      var item:PackerItem = new PackerItem(width, height, tag);
      items.push(item);
      return item;
    }

    /** Forgets every rectangle. */
    public function clear():void {
      items = [];
      free = [];
      width = 0;
      height = 0;
    }

    /** The item added with this tag, or null. */
    public function find(tag:*):PackerItem {
      for (var i:int = 0; i < items.length; i++) {
        if (PackerItem(items[i]).tag == tag) { return items[i]; }
      }
      return null;
    }

    /** The rectangles that did not fit. */
    public function get unplaced():Array {
      var out:Array = [];
      for (var i:int = 0; i < items.length; i++) {
        if (!PackerItem(items[i]).placed) { out.push(items[i]); }
      }
      return out;
    }

    /** Share of the bin covered by rectangles, 0 to 1. */
    public function get occupancy():Number {
      if (width * height == 0) { return 0; }
      var used:Number = 0;
      for (var i:int = 0; i < items.length; i++) {
        var it:PackerItem = items[i];
        if (it.placed) { used += it.width * it.height; }
      }
      return used / (width * height);
    }

    private function nextPowerOfTwo(n:int):int {
      var p:int = 1;
      while (p < n) { p = p * 2; }
      return p;
    }

    /** The order rectangles are tried in: longest side first, then area. */
    private function sorted():Array {
      var order:Array = [];
      for (var i:int = 0; i < items.length; i++) { order.push(items[i]); }
      order.sort(function(a:PackerItem, b:PackerItem):Number {
        var la:int = Math.max(a.sourceWidth, a.sourceHeight);
        var lb:int = Math.max(b.sourceWidth, b.sourceHeight);
        if (la != lb) { return lb - la; }
        return b.sourceWidth * b.sourceHeight - a.sourceWidth * a.sourceHeight;
      });
      return order;
    }

    /**
     * Places every rectangle in the smallest bin it can find, growing from a size that matches the total area
     * up to maxWidth x maxHeight. Returns true when everything fit; otherwise the rectangles that did not are in
     * `unplaced` and the others are placed in the largest bin.
     */
    public function pack():Boolean {
      var area:Number = 0;
      for (var i:int = 0; i < items.length; i++) {
        var it:PackerItem = items[i];
        area += (it.sourceWidth + padding) * (it.sourceHeight + padding);
      }
      var side:int = Math.ceil(Math.sqrt(area));
      var w:int = Math.max(1, Math.min(powerOfTwo ? nextPowerOfTwo(side) : side, maxWidth));
      var h:int = Math.max(1, Math.min(powerOfTwo ? nextPowerOfTwo(side) : side, maxHeight));
      while (true) {
        if (attempt(w, h)) { return true; }
        if (w >= maxWidth && h >= maxHeight) { return false; }
        var grow:Boolean = w <= h ? w < maxWidth : h >= maxHeight;
        if (grow) { w = Math.min(maxWidth, powerOfTwo ? w * 2 : w + Math.max(1, w / 8)); }
        else { h = Math.min(maxHeight, powerOfTwo ? h * 2 : h + Math.max(1, h / 8)); }
      }
      return false;
    }

    /** Places the rectangles in a bin of exactly this size (nothing grows); true when everything fit. */
    public function packInto(binWidth:int, binHeight:int):Boolean {
      var ok:Boolean = attempt(binWidth, binHeight);
      width = binWidth;
      height = binHeight;
      return ok;
    }

    private function attempt(binWidth:int, binHeight:int):Boolean {
      var all:Boolean = true;
      free = [new PackerFree(0, 0, binWidth + padding, binHeight + padding)];
      var order:Array = sorted();
      var usedW:int = 0;
      var usedH:int = 0;
      for (var i:int = 0; i < order.length; i++) {
        var it:PackerItem = order[i];
        it.placed = false;
        it.rotated = false;
        it.width = it.sourceWidth;
        it.height = it.sourceHeight;
        if (!place(it)) { all = false; continue; }
        usedW = Math.max(usedW, it.x + it.width);
        usedH = Math.max(usedH, it.y + it.height);
      }
      width = powerOfTwo ? nextPowerOfTwo(usedW) : usedW;
      height = powerOfTwo ? nextPowerOfTwo(usedH) : usedH;
      return all;
    }

    private function place(it:PackerItem):Boolean {
      var w:int = it.sourceWidth + padding;
      var h:int = it.sourceHeight + padding;
      var bestShort:int = 2147483647;
      var bestLong:int = 2147483647;
      var bx:int = 0;
      var by:int = 0;
      var turn:Boolean = false;
      var found:Boolean = false;
      for (var i:int = 0; i < free.length; i++) {
        var f:PackerFree = free[i];
        var dw:int;
        var dh:int;
        var s:int;
        var l:int;
        if (f.w >= w && f.h >= h) {
          dw = f.w - w;
          dh = f.h - h;
          s = Math.min(dw, dh);
          l = Math.max(dw, dh);
          if (s < bestShort || (s == bestShort && l < bestLong)) {
            bestShort = s; bestLong = l; bx = f.x; by = f.y; turn = false; found = true;
          }
        }
        if (allowRotation && f.w >= h && f.h >= w) {
          dw = f.w - h;
          dh = f.h - w;
          s = Math.min(dw, dh);
          l = Math.max(dw, dh);
          if (s < bestShort || (s == bestShort && l < bestLong)) {
            bestShort = s; bestLong = l; bx = f.x; by = f.y; turn = true; found = true;
          }
        }
      }
      if (!found) { return false; }
      var pw:int = turn ? h : w;
      var ph:int = turn ? w : h;
      it.x = bx;
      it.y = by;
      it.rotated = turn;
      it.width = turn ? it.sourceHeight : it.sourceWidth;
      it.height = turn ? it.sourceWidth : it.sourceHeight;
      it.placed = true;
      cut(bx, by, pw, ph);
      return true;
    }

    /** Removes the placed area from the free rectangles. */
    private function cut(px:int, py:int, pw:int, ph:int):void {
      var next:Array = [];
      var i:int;
      for (i = 0; i < free.length; i++) {
        var f:PackerFree = free[i];
        if (px >= f.x + f.w || px + pw <= f.x || py >= f.y + f.h || py + ph <= f.y) {
          next.push(f);
          continue;
        }
        if (py > f.y) { next.push(new PackerFree(f.x, f.y, f.w, py - f.y)); }
        if (py + ph < f.y + f.h) { next.push(new PackerFree(f.x, py + ph, f.w, f.y + f.h - (py + ph))); }
        if (px > f.x) { next.push(new PackerFree(f.x, f.y, px - f.x, f.h)); }
        if (px + pw < f.x + f.w) { next.push(new PackerFree(px + pw, f.y, f.x + f.w - (px + pw), f.h)); }
      }
      free = prune(next);
    }

    /** Drops the free rectangles that lie inside another one. */
    private function prune(list:Array):Array {
      var out:Array = [];
      for (var i:int = 0; i < list.length; i++) {
        var a:PackerFree = list[i];
        var inside:Boolean = false;
        for (var j:int = 0; j < list.length && !inside; j++) {
          if (i == j) { continue; }
          var b:PackerFree = list[j];
          if (a.x >= b.x && a.y >= b.y && a.x + a.w <= b.x + b.w && a.y + a.h <= b.y + b.h && (i > j || a.w != b.w || a.h != b.h || a.x != b.x || a.y != b.y)) {
            inside = true;
          }
        }
        if (!inside) { out.push(a); }
      }
      return out;
    }
  }
}
