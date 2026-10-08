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

package cherry.collections {
  /** Growable list of values of type T, built on Vector. */
  public class List<T> {
    private var items:Vector.<T>;

    public function List() {
      items = new Vector.<T>();
    }

    /** Appends a value. */
    public function add(value:T):void {
      items.__push(value);
    }

    /** Number of elements. */
    public function get count():int {
      return items.length;
    }

    /** The element at `index`. */
    public function get(index:int):T {
      return items[index];
    }

    /** Replaces the element at `index`. */
    public function set(index:int, value:T):void {
      items[index] = value;
    }

    /** Removes every element. */
    public function clear():void {
      while (items.length > 0) { items.pop(); }
    }

    /** Removes the element at `index`, shifting the following ones down. */
    public function removeAt(index:int):void {
      var j:int = index;
      while (j < items.length - 1) {
        items[j] = items[j + 1];
        j += 1;
      }
      items.pop();
    }

    /** Index of the first element equal to `value`, or -1. */
    public function indexOf(value:T):int {
      var i:int = 0;
      while (i < items.length) {
        if (items[i] == value) { return i; }
        i += 1;
      }
      return -1;
    }

    /** Releases the memory held by the list. */
    public function dispose():void {
      __release(items);
    }
  }
}
