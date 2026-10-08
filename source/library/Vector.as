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
  /**
   * Typed, dense list: `Vector.<int>`, `Vector.<String>`, ... Unlike Array it is
   * strict about the element type and throws RangeError for a bad index.
   */
  public class Vector<T> {
    private var size:int;
    /** When true the length cannot change. */
    public var fixed:Boolean;
    private var data:int;
    private var cap:int;

    public function Vector(length:int = 0, fixed:Boolean = false) {
      this.size = 0;
      this.fixed = false;
      data = 0;
      cap = 0;
      if (length > 0) { setLength(length); }
      this.fixed = fixed;
    }

    /** Number of elements. Setting it cuts the vector, or adds zeros (or nulls) to it; throws a RangeError when the vector is fixed. */
    public function get length():int { return size; }
    public function set length(n:int):void {
      checkFixed();
      if (n < 0) { throw new RangeError("invalid vector length " + n); }
      setLength(n);
    }

    private function grow(min:int):void {
      var nc:int = cap * 2;
      if (nc == 0) { nc = 4; }
      while (nc < min) { nc *= 2; }
      var nd:int = mem_alloc(nc * 8);
      var i:int = 0;
      while (i < size) {
        __cell_store(nd + i * 8, __cell_load(data + i * 8));
        i += 1;
      }
      mem_free(data);
      data = nd;
      cap = nc;
    }

    private function setLength(n:int):void {
      if (n > cap) { grow(n); }
      while (size < n) {
        var zero:T;
        __cell_store(data + size * 8, zero);
        size += 1;
      }
      while (size > n) {
        size -= 1;
        __release_t(__cell_load(data + size * 8));
      }
    }

    private function badIndex(index:int):void {
      throw new RangeError("index " + index + " is out of range");
    }

    private function badFixed():void {
      throw new RangeError("the vector is fixed-length");
    }

    private function check(index:int):void {
      if (uint(index) >= uint(size)) { badIndex(index); }
    }

    private function checkFixed():void {
      if (fixed) { badFixed(); }
    }

    /** Appends a value and returns the new length. */
    public function __push(value:T):int {
      checkFixed();
      if (size >= cap) { grow(size + 1); }
      __cell_store(data + size * 8, __retain_t(value));
      size += 1;
      return size;
    }

    /** Appends the values and returns the new length. */
    public function push(...args):int {
      checkFixed();
      var i:int = 0;
      while (i < args.length) { __push(args[i]); i += 1; }
      return size;
    }

    public function __get(index:int):T {
      check(index);
      return __cell_load(data + index * 8);
    }

    public function __set(index:int, value:T):void {
      if (uint(index) >= uint(size)) { setEnd(index, value); return; }
      __replace_t(data + index * 8, value);
    }

    private function setEnd(index:int, value:T):void {
      if (index == size && !fixed) { __push(value); return; }
      badIndex(index);
    }

    /** Removes and returns the last element. */
    public function pop():T {
      checkFixed();
      if (size == 0) { throw new RangeError("pop on empty Vector"); }
      size -= 1;
      return __cell_load(data + size * 8);
    }

    /** Removes and returns the first element. */
    public function shift():T {
      checkFixed();
      if (size == 0) { throw new RangeError("shift on empty Vector"); }
      var first:T = __cell_load(data);
      var i:int = 1;
      while (i < size) { __cell_store(data + (i - 1) * 8, __cell_load(data + i * 8)); i += 1; }
      size -= 1;
      return first;
    }

    /** Inserts the values at the start and returns the new length. */
    public function unshift(...args):int {
      checkFixed();
      var k:int = args.length;
      if (k == 0) { return size; }
      if (size + k > cap) { grow(size + k); }
      var i:int = size - 1;
      while (i >= 0) { __cell_store(data + (i + k) * 8, __cell_load(data + i * 8)); i -= 1; }
      size += k;
      i = 0;
      while (i < k) {
        var v:T = args[i];
        __cell_store(data + i * 8, __retain_t(v));
        i += 1;
      }
      return size;
    }

    /** Inserts `value` at `index`. */
    public function insertAt(index:int, value:T):void {
      checkFixed();
      var at:int = index;
      if (at < 0) { at += size; }
      if (at < 0) { at = 0; }
      if (at > size) { at = size; }
      if (size >= cap) { grow(size + 1); }
      var i:int = size - 1;
      while (i >= at) { __cell_store(data + (i + 1) * 8, __cell_load(data + i * 8)); i -= 1; }
      __cell_store(data + at * 8, __retain_t(value));
      size += 1;
    }

    /** Removes and returns the element at `index`. */
    public function removeAt(index:int):T {
      checkFixed();
      var at:int = index;
      if (at < 0) { at += size; }
      check(at);
      var v:T = __cell_load(data + at * 8);
      var i:int = at + 1;
      while (i < size) { __cell_store(data + (i - 1) * 8, __cell_load(data + i * 8)); i += 1; }
      size -= 1;
      return v;
    }

    /** Reverses the order in place and returns this vector. */
    public function reverse():Vector.<T> {
      var i:int = 0;
      var j:int = size - 1;
      while (i < j) {
        var t:T = __cell_load(data + i * 8);
        __cell_store(data + i * 8, __cell_load(data + j * 8));
        __cell_store(data + j * 8, t);
        i += 1;
        j -= 1;
      }
      return this;
    }

    /** Joins the elements into a string. */
    public function join(sep:String = ","):String {
      var s:String = "";
      var i:int = 0;
      while (i < size) {
        if (i > 0) { s = s + sep; }
        var v:T = __cell_load(data + i * 8);
        s = s + __str(v);
        i += 1;
      }
      return s;
    }

    public function toString():String { return join(","); }

    /** Index of the first element equal to `item`, or -1. */
    public function indexOf(item:T, from:int = 0):int {
      var i:int = from;
      if (i < 0) { i += size; }
      if (i < 0) { i = 0; }
      while (i < size) {
        var v:T = __cell_load(data + i * 8);
        if (v == item) { return i; }
        i += 1;
      }
      return -1;
    }

    /** Index of the last element equal to `item`, or -1. */
    public function lastIndexOf(item:T, from:int = 2147483647):int {
      var i:int = from;
      if (i >= size) { i = size - 1; }
      while (i >= 0) {
        var v:T = __cell_load(data + i * 8);
        if (v == item) { return i; }
        i -= 1;
      }
      return -1;
    }

    /** Copy of the elements from `start` up to (not including) `end`. */
    public function slice(startIndex:int = 0, endIndex:int = 16777215):Vector.<T> {
      var s:int = startIndex;
      var e:int = endIndex;
      if (s < 0) { s += size; }
      if (e < 0) { e += size; }
      if (s < 0) { s = 0; }
      if (e > size) { e = size; }
      var out:Vector.<T> = new Vector.<T>();
      while (s < e) { out.__push(__cell_load(data + s * 8)); s += 1; }
      return out;
    }

    /** New vector with this vector's elements followed by those of the arguments. */
    public function concat(...args):Vector.<T> {
      var out:Vector.<T> = slice();
      var i:int = 0;
      while (i < args.length) {
        var a:* = args[i];
        if (a is Vector.<T>) {
          var other:Vector.<T> = a;
          var j:int = 0;
          while (j < other.length) { out.__push(other.__get(j)); j += 1; }
        } else {
          var one:T = a;
          out.__push(one);
        }
        i += 1;
      }
      return out;
    }

    /** Calls `callback(element, index, vector)` for each element. */
    public function forEach(callback:Function, thisObject:* = null):void {
      var i:int = 0;
      while (i < size) { callback(__cell_load(data + i * 8), i, this); i += 1; }
    }

    /** New vector with the results of `callback(element, index, vector)`. */
    public function map(callback:Function, thisObject:* = null):Vector.<T> {
      var out:Vector.<T> = new Vector.<T>();
      var i:int = 0;
      while (i < size) {
        var r:T = callback(__cell_load(data + i * 8), i, this);
        out.__push(r);
        i += 1;
      }
      return out;
    }

    /** New vector with the elements for which `callback` is true. */
    public function filter(callback:Function, thisObject:* = null):Vector.<T> {
      var out:Vector.<T> = new Vector.<T>();
      var i:int = 0;
      while (i < size) {
        var v:T = __cell_load(data + i * 8);
        if (callback(v, i, this)) { out.__push(v); }
        i += 1;
      }
      return out;
    }

    /** True when `callback` is true for at least one element. */
    public function some(callback:Function, thisObject:* = null):Boolean {
      var i:int = 0;
      while (i < size) {
        if (callback(__cell_load(data + i * 8), i, this)) { return true; }
        i += 1;
      }
      return false;
    }

    /** True when `callback` is true for every element. */
    public function every(callback:Function, thisObject:* = null):Boolean {
      var i:int = 0;
      while (i < size) {
        if (!callback(__cell_load(data + i * 8), i, this)) { return false; }
        i += 1;
      }
      return true;
    }

    /** Sorts in place with `compare(a, b):Number` and returns this vector. */
    public function sort(compare:Function):Vector.<T> {
      var i:int = 1;
      while (i < size) {
        var v:T = __cell_load(data + i * 8);
        var j:int = i - 1;
        while (j >= 0 && compare(__cell_load(data + j * 8), v) > 0) {
          __cell_store(data + (j + 1) * 8, __cell_load(data + j * 8));
          j -= 1;
        }
        __cell_store(data + (j + 1) * 8, v);
        i += 1;
      }
      return this;
    }

    public function dispose():void {
      var i:int = 0;
      while (i < size) {
        __release_t(__cell_load(data + i * 8));
        i += 1;
      }
      mem_free(data);
      size = 0;
      data = 0;
      cap = 0;
    }
  }
}
