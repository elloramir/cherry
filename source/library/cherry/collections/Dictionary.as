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
  /** Hash map from any key to any value. Keys are compared by value (numbers and strings by content, objects by reference). */
  public class Dictionary {
    private var keys:Array;
    private var values:Array;
    /** Number of entries. */
    public var count:int;
    private var table:int;
    private var cap:int;

    public function Dictionary() {
      keys = new Array();
      values = new Array();
      count = 0;
      table = 0;
      cap = 0;
    }

    private function rebuild(newCap:int):void {
      if (table != 0) { mem_free(table); }
      cap = newCap;
      table = mem_alloc(cap * 4);
      var i:int = 0;
      while (i < cap) { mem_store_i32(table + i * 4, 0); i += 1; }
      i = 0;
      while (i < keys.length) { slotFor(i); i += 1; }
    }

    private function slotFor(index:int):void {
      var h:int = value_hash(keys[index]) & (cap - 1);
      while (mem_load_i32(table + h * 4) != 0) { h = (h + 1) & (cap - 1); }
      mem_store_i32(table + h * 4, index + 1);
    }

    private function indexOfKey(key:*):int {
      if (cap == 0) { return -1; }
      var h:int = value_hash(key) & (cap - 1);
      while (true) {
        var e:int = mem_load_i32(table + h * 4);
        if (e == 0) { return -1; }
        if (value_equal(keys[e - 1], key)) { return e - 1; }
        h = (h + 1) & (cap - 1);
      }
      return -1;
    }

    /** Stores `value` under `key`, replacing an existing entry. */
    public function set(key:*, value:*):void {
      var i:int = indexOfKey(key);
      if (i < 0) {
        keys.__push(key);
        values.__push(value);
        count += 1;
        if (keys.length * 2 > cap) { rebuild(cap == 0 ? 16 : cap * 2); }
        else { slotFor(keys.length - 1); }
      } else {
        values[i] = value;
      }
    }

    /** The value stored under `key`, or null. */
    public function get(key:*):* {
      var i:int = indexOfKey(key);
      if (i < 0) { return null; }
      return values[i];
    }

    /** True when `key` is present. */
    public function has(key:*):Boolean {
      return indexOfKey(key) >= 0;
    }

    /** Removes the entry for `key` (does nothing when absent). */
    public function remove(key:*):void {
      var i:int = indexOfKey(key);
      if (i < 0) { return; }
      keys[i] = keys[keys.length - 1];
      values[i] = values[values.length - 1];
      keys.pop();
      values.pop();
      count -= 1;
      rebuild(cap);
    }

    public function __get(key:*):* {
      return get(key);
    }

    public function __set(key:*, value:*):void {
      set(key, value);
    }

    /** The i-th key, in insertion order (changes after remove). */
    public function keyAt(i:int):* {
      return keys[i];
    }

    /** The i-th value, in the order of keyAt(). */
    public function valueAt(i:int):* {
      return values[i];
    }

    /** Releases the memory held by the dictionary. */
    public function dispose():void {
      if (table != 0) { mem_free(table); table = 0; cap = 0; }
      __release(keys);
      __release(values);
    }
  }
}
