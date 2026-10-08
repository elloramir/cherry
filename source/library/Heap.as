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
  /*
   * The memory manager: a size-class allocator over the module's linear memory, reference counts for
   * the objects the compiler allocates, and the boxes that carry values of type *.
   *
   * Everything here works on plain ints and Numbers (addresses), never on references, because the
   * compiler would otherwise wrap each use in the very retain/release calls defined here.
   *
   * Memory map: 0..8 null, 8..152 allocator state (heap top, the address of the big free list table, the number of blocks allocated so far at 16 and of blocks freed at 148,
   * and the small free lists from 20),
   * 152 scratch buffer for number formatting, 0x200.. string literals, 0x10000.. the heap.
   *
   * Block layout: [size:u32][refs:u32] then the payload, 8-aligned. The refs word doubles as the free-list
   * link while the block is free. Managed objects (__gcAlloc) have bit 31 of refs set and the count in
   * the low 29 bits (bit 30 marks a string, whose block starts 8 bytes before the reference; bit 29 marks an
   * object that has weak references to it); blocks from memAlloc and anything below the heap (literals) are never counted.
   */

  internal function heapInit():void {
    __memFill(8, 0, 148);
    __memStoreI32(8, __memLoadI32(4));
    var t:int = heapGrow(360);
    __memFill(t, 0, 352);
    __memStoreI32(12, t);
  }

  /** Big blocks come in four sizes per power of two, so a block is wasted by at most a quarter. */
  internal function heapRound(need:int):int {
    var h:int = 8;
    while ((1 << (h + 1)) < need) { h += 1; }
    var step:int = 1 << (h - 2);
    return (need + step - 1) & -step;
  }

  /** The address of the free list head for a rounded big size. */
  internal function heapSlot(size:int):int {
    var h:int = 8;
    while ((1 << (h + 1)) < size) { h += 1; }
    return __memLoadI32(12) + (4 * (h - 8) + (size >> (h - 2)) - 5) * 4;
  }

  /** Allocates `size` bytes; returns the payload address or 0. */
  internal function heapAlloc(size:int):int {
    __memStoreI32(16, __memLoadI32(16) + 1);
    var need:int = (size + 15) & -8;
    var b:int;
    if (need <= 256) {
      var slot:int = 16 + (need >> 3) * 4;
      b = __memLoadI32(slot);
      if (b != 0) {
        __memStoreI32(slot, __memLoadI32(b + 4));
        __memStoreI32(b + 4, 0);
        return b + 8;
      }
    } else {
      if (need > 1073741824) { return 0; }
      if (__memLoadI32(8) == 0) { heapInit(); }
      need = heapRound(need);
      var head:int = heapSlot(need);
      b = __memLoadI32(head);
      if (b != 0) {
        __memStoreI32(head, __memLoadI32(b + 4));
        __memStoreI32(b + 4, 0);
        return b + 8;
      }
    }
    return heapGrow(need);
  }

  /** Carves a new block off the top of the heap, growing the memory when needed. */
  internal function heapGrow(need:int):int {
    var top:Number = __memLoadI32(8);
    if (top == 0) { heapInit(); top = __memLoadI32(8); }
    var ptr:Number = (int(top) + 7) & -8;
    var end:Number = ptr + need;
    var have:Number = __memPages() * 65536;
    if (end > have) {
      if (end > 2147483647) { return 0; }
      if (__memGrow(Math.ceil((end - have) / 65536)) < 0) { return 0; }
    }
    __memStoreI32(ptr, need);
    __memStoreI32(ptr + 4, 0);
    __memStoreI32(8, ptr + need);
    return ptr + 8;
  }

  /** Returns a block to its free list. */
  internal function __heapFree(p:int):void {
    if (p < __memLoadI32(4)) { return; }
    __memStoreI32(148, __memLoadI32(148) + 1);
    var ptr:int = p - 8;
    var bsize:int = __memLoadI32(ptr);
    if (bsize <= 256) {
      var slot:int = 16 + (bsize >> 3) * 4;
      __memStoreI32(ptr + 4, __memLoadI32(slot));
      __memStoreI32(slot, ptr);
    } else {
      var head:int = heapSlot(bsize);
      __memStoreI32(ptr + 4, __memLoadI32(head));
      __memStoreI32(head, ptr);
    }
  }

  /** Raw memory for the lib (strings, array storage). */
  internal function memAlloc(size:int):int {
    return heapAlloc(size);
  }

  internal function memFree(p:int):void {
    __heapFree(p);
  }

  /** A zeroed, reference-counted block (count 0: its owners retain it). */
  internal function __gcAlloc(size:int):int {
    var p:int = heapAlloc(size);
    if (p == 0) { return 0; }
    __memFill(p, 0, size);
    __memStoreI32(p - 4, 2147483648);
    return p;
  }

  internal function __gcRetain(p:int):int {
    if (p < __memLoadI32(4)) { return p; }
    var rc:Number = __memLoadI32(p - 4);
    if (rc >= 2147483648) { __memStoreI32(p - 4, rc + 1); }
    return p;
  }

  /** Drops one reference; true when the object has no owners left and the caller must free it. */
  internal function __gcRelease(p:int):Boolean {
    if (p < __memLoadI32(4)) { return false; }
    var rc:Number = __memLoadI32(p - 4);
    if (rc < 2147483648) { return false; }
    if ((rc & 536870911) <= 1) {
      __memStoreI32(p - 4, rc & 1610612736);
      return true;
    }
    __memStoreI32(p - 4, rc - 1);
    return false;
  }

  /** Frees an object whose count reached zero: strings carry a length word before the block, boxes release what they hold. */
  internal function __gcFree(p:int):void {
    if (p < __memLoadI32(4)) { return; }
    if (__memLoadI32(p - 4) == 1073741824) {
      __heapFree(p - 8);
      return;
    }
    if (__memLoadI32(p) == 1112496177) {
      var tag:int = __memLoadI32(p + 4);
      if (tag == 2 || tag == 3) {
        var inner:int = __memLoadF64(p + 8);
        if (__gcRelease(inner)) { __gcFree(inner); }
      }
    } else {
      __destroy(p);
    }
    __heapFree(p);
  }

  /*
   * Boxes: [magic:u32][tag:u32][value:f64]. Tags: 0 number, 1 boolean, 2 string, 3 object, 4 null.
   * The value of a string or object box is the address of the reference.
   */

  internal function isBox(p:int):Boolean {
    if (p == 0) { return false; }
    if (p > __memPages() * 65536 - 16) { return false; }
    return __memLoadI32(p) == 1112496177;
  }

  internal function boxAlloc(tag:int):int {
    var p:int = __gcAlloc(16);
    __memStoreI32(p, 1112496177);
    __memStoreI32(p + 4, tag);
    return p;
  }

  internal function __boxF64(v:Number):int {
    var p:int = boxAlloc(0);
    __memStoreF64(p + 8, v);
    return p;
  }

  internal function __boxRef(ref:int, tag:int):int {
    var p:int = boxAlloc(tag);
    __memStoreF64(p + 8, tag == 2 || tag == 3 ? __gcRetain(ref) : ref);
    return p;
  }

  internal function __unboxF64(p:int):Number {
    if (!isBox(p)) { return 0; }
    var tag:int = __memLoadI32(p + 4);
    if (tag == 0 || tag == 1) { return __memLoadF64(p + 8); }
    return 0;
  }

  internal function __unboxRef(p:int):int {
    if (p == 0) { return 0; }
    if (!isBox(p)) { return p; }
    return __memLoadF64(p + 8);
  }

  /** The kind of an untyped value: 0 number, 1 boolean, 2 string, 3 object, 4 null, 5 undefined (the empty reference). */
  internal function __boxTag(p:int):Number {
    if (p == 0) { return 5; }
    if (!isBox(p)) { return 3; }
    return __memLoadI32(p + 4);
  }

  /** A null reference, or a box holding null or an empty reference. */
  internal function valueIsNull(p:int):Boolean {
    if (p == 0) { return true; }
    if (!isBox(p)) { return false; }
    var tag:int = __memLoadI32(p + 4) & 255;
    var v:Number = __memLoadF64(p + 8);
    return tag == 4 || ((tag == 2 || tag == 3) && int(v) == 0);
  }

  internal function __valueEqual(a:int, b:int):Boolean {
    if (a == b) { return true; }
    if (a == 0 || b == 0) { return valueIsNull(a == 0 ? b : a); }
    if (!isBox(a) || !isBox(b)) { return false; }
    var ta:int = __memLoadI32(a + 4) & 255;
    var tb:int = __memLoadI32(b + 4) & 255;
    if (ta != tb) { return false; }
    var va:Number = __memLoadF64(a + 8);
    var vb:Number = __memLoadF64(b + 8);
    if (ta == 2) {
      if (int(va) == 0 || int(vb) == 0) { return int(va) == int(vb); }
      return __strEqual(__addrStr(va), __addrStr(vb));
    }
    if (ta == 3) { return int(va) == int(vb); }
    return va == vb;
  }

  /** Hash consistent with __valueEqual: numbers by value, strings by content, everything else by reference. */
  internal function __valueHash(a:int):Number {
    if (a == 0) { return 0; }
    var h:int = 0;
    if (isBox(a)) {
      var tag:int = __memLoadI32(a + 4) & 255;
      var v:Number = __memLoadF64(a + 8);
      if (tag == 2) {
        var c:int = int(v);
        h = 5381;
        while (__memLoadU8(c) != 0) {
          h = (h * 33 + __memLoadU8(c)) & 2147483647;
          c += 1;
        }
        return h;
      } else if (tag == 3) {
        h = int(v);
      } else {
        if (v == 0) { v = 0; }
        __memStoreF64(152, v);
        h = __memLoadI32(152) ^ __memLoadI32(156);
      }
    } else {
      h = a;
    }
    h = h ^ (h >>> 20) ^ (h >>> 12);
    h = h ^ (h >>> 7) ^ (h >>> 4);
    return h & 2147483647;
  }

  internal function __valueTruthy(a:int):Boolean {
    if (a == 0) { return false; }
    if (!isBox(a)) { return true; }
    var tag:int = __memLoadI32(a + 4) & 255;
    var v:Number = __memLoadF64(a + 8);
    if (tag == 0) { return v != 0 && v == v; }
    if (tag == 1) { return v != 0; }
    if (tag == 2) { return int(v) != 0 && __memLoadU8(int(v)) != 0; }
    if (tag == 4) { return false; }
    return int(v) != 0;
  }

  /** The text of a number the way ActionScript prints it. */
  internal function numFormat(mode:int, v:Number, digits:Number):String {
    var buf:int = __memLoadI32(160);
    if (buf == 0) {
      buf = heapAlloc(512);
      __memStoreI32(160, buf);
    }
    return strCopy(buf, number_format(mode, v, digits, buf));
  }

  /** The text of a number as ActionScript prints it: the host writes it, whole or not. */
  internal function __numStr(v:Number):String {
    return numFormat(0, v, 0);
  }

  /** The string behind a box (or a plain reference). */
  internal function __strOfBox(p:int):String {
    if (p == 0) { return null; }
    if (!isBox(p)) { return "[object Object]"; }
    var tag:int = __memLoadI32(p + 4);
    var v:Number = __memLoadF64(p + 8);
    if (tag == 2) { return __addrStr(int(v)); }
    if (tag == 1) { return v != 0 ? "true" : "false"; }
    if (tag == 4) { return null; }
    if (tag == 0) { return __numStr(v); }
    return null;
  }

  /** A persistent eight byte buffer for byte order conversions. */
  internal function scratch8():int {
    var b:int = __memLoadI32(164);
    if (b == 0) {
      b = heapAlloc(8);
      __memStoreI32(164, b);
    }
    return b;
  }

  /** Number(x) for an untyped value: numbers and booleans as they are, text parsed, null as 0, objects as NaN. */
  internal function __anyToNumber(p:int):Number {
    var tag:Number = __boxTag(p);
    if (tag == 0 || tag == 1) { return __unboxF64(p); }
    if (tag == 2) {
      var v:Number = __memLoadF64(p + 8);
      if (int(v) == 0 || __memLoadI32(int(v) - 8) == 0) { return 0; }
      return __toNumber(__addrStr(int(v)));
    }
    if (tag == 4) { return 0; }
    return 0 / 0;
  }

  /** a % b for Numbers with the sign of a: exact, because every subtraction takes away a power-of-two multiple of b that is no larger than what is left. */
  internal function __numMod(a:Number, b:Number):Number {
    if (a != a || b != b || a == 1 / 0 || a == -1 / 0 || b == 0) { return 0 / 0; }
    if (b == 1 / 0 || b == -1 / 0) { return a; }
    var r:Number = a < 0 ? -a : a;
    var m:Number = b < 0 ? -b : b;
    if (r < m) { return a; }
    var s:Number = m;
    while (s + s <= r) { s += s; }
    while (true) {
      if (r >= s) { r -= s; }
      if (s == m) { break; }
      s /= 2;
    }
    return a < 0 ? -r : r;
  }

  /** a == b for two untyped values: same kinds compare by value, text and numbers compare as numbers. */
  internal function __looseEquals(a:int, b:int):Boolean {
    if (a == b) { return true; }
    var ta:Number = __boxTag(a);
    var tb:Number = __boxTag(b);
    if (ta == 4 || tb == 4 || ta == 5 || tb == 5) { return valueIsNull(a) && valueIsNull(b); }
    if (ta == tb) { return __valueEqual(a, b); }
    if (ta == 3 || tb == 3) { return false; }
    return __anyToNumber(a) == __anyToNumber(b);
  }

  /** a === b for two untyped values: the kinds must match too. */
  internal function __strictEquals(a:int, b:int):Boolean {
    if (a == b) { return true; }
    if (__boxTag(a) != __boxTag(b)) { return false; }
    return __valueEqual(a, b);
  }
}
