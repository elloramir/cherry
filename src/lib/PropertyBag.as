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

package {
  /** The named properties of a dynamic object (internal). */
  internal class PropertyBag {
    private var keys:int;
    private var cap:int;
    private var n:int;
    private var values:Array = [];

    public function dispose():void {
      var i:int = 0;
      while (i < n) {
        var k:int = mem_load_i32(keys + i * 4);
        if (gcRelease(k)) { gcFree(k); }
        i += 1;
      }
      mem_free(keys);
      keys = 0;
      n = 0;
    }

    private function find(key:String):int {
      var kp:int = __str_addr(key);
      var len:int = mem_load_i32(kp - 8);
      var i:int = 0;
      while (i < n) {
        var p:int = mem_load_i32(keys + i * 4);
        if (p == kp || (mem_load_i32(p - 8) == len && __strEqual(__addr_str(p), key))) { return i; }
        i += 1;
      }
      return -1;
    }

    public function get(key:String):* {
      var i:int = find(key);
      return i < 0 ? null : values[i];
    }

    public function set(key:String, value:*):void {
      var i:int = find(key);
      if (i < 0) {
        if (n >= cap) {
          var nc:int = cap == 0 ? 4 : cap * 2;
          var nk:int = mem_alloc(nc * 4);
          mem_copy(nk, keys, n * 4);
          mem_free(keys);
          keys = nk;
          cap = nc;
        }
        mem_store_i32(keys + n * 4, gcRetain(__str_addr(key)));
        n += 1;
        values.__push(value);
      } else {
        values[i] = value;
      }
    }

    /** Sets an existing property; false when there is none. */
    public function replace(key:String, value:*):Boolean {
      var i:int = find(key);
      if (i < 0) { return false; }
      values[i] = value;
      return true;
    }

    public function has(key:String):Boolean { return find(key) >= 0; }

    public function remove(key:String):Boolean {
      var i:int = find(key);
      if (i < 0) { return false; }
      var old:int = mem_load_i32(keys + i * 4);
      if (gcRelease(old)) { gcFree(old); }
      mem_copy(keys + i * 4, keys + (i + 1) * 4, (n - i - 1) * 4);
      n -= 1;
      values.splice(i, 1);
      return true;
    }

    public function get count():int { return n; }
    public function keyAt(i:int):String { return __addr_str(mem_load_i32(keys + i * 4)); }
    public function valueAt(i:int):* { return values[i]; }
  }
}
