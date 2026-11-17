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

package cherry.lua {
  import cherry.collections.Dictionary;

  /**
   * A Lua table: a list part for the keys 1..n and a hash part for the rest. Keys and values are the values of Lua (null, Boolean,
   * Number, String, LuaTable, LuaFunction or a native Function); a number with an integer value is the same key as that integer.
   */
  public class LuaTable {
    /** The metatable, or null. */
    public var meta:LuaTable;
    internal var arr:Array = new Array();
    internal var uid:int = 0;
    private var index:Dictionary;
    private var ks:Array;
    private var vs:Array;

    /** The value at `key`, or null. */
    public function get(key:*):* {
      if (key is Number) {
        var n:Number = key;
        if (n >= 1 && n <= arr.length && n == Math.floor(n)) { return arr[int(n) - 1]; }
      }
      if (index == null || !index.has(key)) { return null; }
      return vs[index.get(key)];
    }

    /** Sets the value at `key`; null removes it. */
    public function set(key:*, value:*):void {
      if (key == null) { throw new LuaError("table index is nil"); }
      if (key is Number) {
        var n:Number = key;
        if (n != n) { throw new LuaError("table index is NaN"); }
        if (n >= 1 && n == Math.floor(n)) {
          var len:int = arr.length;
          if (n <= len) {
            arr[int(n) - 1] = value;
            if (value == null && n == len) { trim(); }
            return;
          }
          if (n == len + 1) {
            if (value == null) { dropHash(key); return; }
            arr.push(value);
            dropHash(key);
            migrate();
            return;
          }
        }
      }
      if (value == null) {
        if (index != null && index.has(key)) { vs[index.get(key)] = null; }
        return;
      }
      if (index == null) {
        index = new Dictionary();
        ks = new Array();
        vs = new Array();
      }
      if (index.has(key)) { vs[index.get(key)] = value; return; }
      index.set(key, ks.length);
      ks.push(key);
      vs.push(value);
    }

    private function trim():void {
      var n:int = arr.length;
      while (n > 0 && arr[n - 1] == null) { n--; }
      arr.length = n;
    }

    private function dropHash(key:*):void {
      if (index != null && index.has(key)) { vs[index.get(key)] = null; }
    }

    private function migrate():void {
      if (index == null) { return; }
      for (;;) {
        var k:Number = arr.length + 1;
        if (!index.has(k)) { return; }
        var p:int = index.get(k);
        var v:* = vs[p];
        if (v == null) { return; }
        vs[p] = null;
        arr.push(v);
      }
    }

    /** The border: the count of the list part (what `#t` gives). */
    public function get length():int { return arr.length; }

    /** The pair after `key` as [key, value], starting with the first one for null; null at the end. */
    public function next(key:*):Array {
      var i:int = 0;
      var hashStart:int = 0;
      if (key != null) {
        var found:Boolean = false;
        if (key is Number) {
          var n:Number = key;
          if (n >= 1 && n <= arr.length && n == Math.floor(n)) { i = int(n); found = true; }
        }
        if (!found) {
          if (index == null || !index.has(key)) { throw new LuaError("invalid key to 'next'"); }
          i = arr.length;
          hashStart = int(index.get(key)) + 1;
        }
      }
      for (; i < arr.length; i++) {
        if (arr[i] != null) { return [i + 1, arr[i]]; }
      }
      if (ks == null) { return null; }
      for (var j:int = hashStart; j < ks.length; j++) {
        if (vs[j] != null) { return [ks[j], vs[j]]; }
      }
      return null;
    }

    /** The count of keys that have a value. */
    public function get count():int {
      var c:int = 0;
      for (var i:int = 0; i < arr.length; i++) { if (arr[i] != null) { c++; } }
      if (vs != null) { for (var j:int = 0; j < vs.length; j++) { if (vs[j] != null) { c++; } } }
      return c;
    }

    /** The list part as an Array (1..n). */
    public function toArray():Array { return arr.slice(); }

    /** A table whose list part is the items of `items`. */
    public static function fromArray(items:Array):LuaTable {
      var t:LuaTable = new LuaTable();
      for (var i:int = 0; i < items.length; i++) { t.set(i + 1, items[i]); }
      return t;
    }
  }
}
