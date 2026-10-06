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
  /** The named properties of a dynamic object (internal). Small bags are scanned, bigger ones are hashed. */
  internal class PropertyBag {
    private var keys:int;
    private var vals:int;
    private var cap:int;
    private var n:int;
    private var table:int;
    private var tcap:int;

    public function dispose():void {
      var i:int = 0;
      while (i < n) {
        var k:int = mem_load_i32(keys + i * 8);
        if (gcRelease(k)) { gcFree(k); }
        var v:int = mem_load_i32(vals + i * 4);
        if (gcRelease(v)) { gcFree(v); }
        i += 1;
      }
      mem_free(keys);
      mem_free(vals);
      mem_free(table);
      keys = 0;
      vals = 0;
      table = 0;
      n = 0;
    }

    private function hashOf(kp:int):int {
      var h:int = 5381;
      var c:int = mem_load_u8(kp);
      while (c != 0) {
        h = (h * 33 + c) & 2147483647;
        kp += 1;
        c = mem_load_u8(kp);
      }
      return h;
    }

    private function find(key:String):int {
      var kp:int = __str_addr(key);
      var len:int = mem_load_i32(kp - 8);
      var h:int = hashOf(kp);
      var i:int;
      var p:int;
      if (n <= 8) {
        i = 0;
        while (i < n) {
          if (mem_load_i32(keys + i * 8 + 4) == h) {
            p = mem_load_i32(keys + i * 8);
            if (p == kp || (mem_load_i32(p - 8) == len && __strEqual(__addr_str(p), key))) { return i; }
          }
          i += 1;
        }
        return -1;
      }
      var slot:int = h & (tcap - 1);
      var e:int = mem_load_i32(table + slot * 4);
      while (e != 0) {
        i = e - 1;
        if (mem_load_i32(keys + i * 8 + 4) == h) {
          p = mem_load_i32(keys + i * 8);
          if (p == kp || (mem_load_i32(p - 8) == len && __strEqual(__addr_str(p), key))) { return i; }
        }
        slot = (slot + 1) & (tcap - 1);
        e = mem_load_i32(table + slot * 4);
      }
      return -1;
    }

    private function rebuild():void {
      var want:int = 32;
      while (want < n * 2) { want = want * 2; }
      if (table != 0) { mem_free(table); }
      table = mem_alloc(want * 4);
      mem_fill(table, 0, want * 4);
      tcap = want;
      var i:int = 0;
      while (i < n) {
        var slot:int = mem_load_i32(keys + i * 8 + 4) & (tcap - 1);
        while (mem_load_i32(table + slot * 4) != 0) { slot = (slot + 1) & (tcap - 1); }
        mem_store_i32(table + slot * 4, i + 1);
        i += 1;
      }
    }

    public function get(key:String):* {
      var i:int = find(key);
      if (i < 0) { return null; }
      return mem_load_ptr(vals + i * 4);
    }

    /** Puts the value in slot i, letting go of the one that was there. */
    private function store(i:int, value:*):void {
      var old:int = mem_load_i32(vals + i * 4);
      mem_store_ptr(vals + i * 4, gc_retain_ref(value));
      if (gcRelease(old)) { gcFree(old); }
    }

    public function set(key:String, value:*):void {
      var i:int = find(key);
      if (i < 0) {
        if (n >= cap) {
          var nc:int = cap == 0 ? 4 : cap * 2;
          var nk:int = mem_alloc(nc * 8);
          var nv:int = mem_alloc(nc * 4);
          mem_copy(nk, keys, n * 8);
          mem_copy(nv, vals, n * 4);
          mem_free(keys);
          mem_free(vals);
          keys = nk;
          vals = nv;
          cap = nc;
        }
        var kp:int = __str_addr(key);
        mem_store_i32(keys + n * 8, gcRetain(kp));
        mem_store_i32(keys + n * 8 + 4, hashOf(kp));
        mem_store_ptr(vals + n * 4, gc_retain_ref(value));
        n += 1;
        if (n > 8 && n * 2 > tcap) { rebuild(); }
        else if (n > 8) {
          var slot:int = mem_load_i32(keys + (n - 1) * 8 + 4) & (tcap - 1);
          while (mem_load_i32(table + slot * 4) != 0) { slot = (slot + 1) & (tcap - 1); }
          mem_store_i32(table + slot * 4, n);
        }
      } else {
        store(i, value);
      }
    }

    /** Sets an existing property; false when there is none. */
    public function replace(key:String, value:*):Boolean {
      var i:int = find(key);
      if (i < 0) { return false; }
      store(i, value);
      return true;
    }

    public function has(key:String):Boolean { return find(key) >= 0; }

    public function remove(key:String):Boolean {
      var i:int = find(key);
      if (i < 0) { return false; }
      var old:int = mem_load_i32(keys + i * 8);
      var oldv:int = mem_load_i32(vals + i * 4);
      mem_copy(keys + i * 8, keys + (i + 1) * 8, (n - i - 1) * 8);
      mem_copy(vals + i * 4, vals + (i + 1) * 4, (n - i - 1) * 4);
      n -= 1;
      if (gcRelease(old)) { gcFree(old); }
      if (gcRelease(oldv)) { gcFree(oldv); }
      if (n > 8) { rebuild(); }
      return true;
    }

    public function get count():int { return n; }
    public function keyAt(i:int):String { return __addr_str(mem_load_i32(keys + i * 8)); }
    public function valueAt(i:int):* { return mem_load_ptr(vals + i * 4); }
  }
}
