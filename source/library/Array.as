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
   * Ordered list of values of any type, indexed from zero.
   * Reading past the end gives null; writing past the end grows the array.
   */
  public class Array {
    /** Sort option: ignore case when comparing strings. */
    public static const CASEINSENSITIVE:int = 1;
    /** Sort option: sort from the highest value to the lowest. */
    public static const DESCENDING:int = 2;
    /** Sort option: compare the values as numbers. */
    public static const NUMERIC:int = 16;

    /** Number of elements. */
    public var length:int;
    /** Position of the match in the input; set on the arrays returned by RegExp.exec and String.match. */
    public var index:int;
    /** The searched string; set on the arrays returned by RegExp.exec. */
    public var input:String;
    private var data:int;
    private var cap:int;

    public function Array() {
      length = 0;
      data = 0;
      cap = 0;
    }

    private function grow():void {
      var nc:int = cap * 2;
      if (nc == 0) { nc = 4; }
      var nd:int = mem_alloc(nc * 8);
      var i:int = 0;
      while (i < length) {
        mem_store_ptr(nd + i * 8, mem_load_ptr(data + i * 8));
        i += 1;
      }
      mem_free(data);
      data = nd;
      cap = nc;
    }

    private function reserve(n:int):void {
      while (cap < n) { grow(); }
    }

    // Raw slot access: moves ownership, no reference counting.
    private function rawGet(i:int):* { return mem_load_ptr(data + i * 8); }
    private function rawSet(i:int, v:*):void { mem_store_ptr(data + i * 8, v); }

    private function pushOwned(value:*):void {
      if (length >= cap) { grow(); }
      mem_store_ptr(data + length * 8, value);
      length += 1;
    }

    private function pushHole():void {
      if (length >= cap) { grow(); }
      mem_store_i32(data + length * 8, 0);
      length += 1;
    }

    /** Appends one value and returns the new length (fast path of push). */
    public function __push(value:*):int {
      if (length >= cap) { grow(); }
      mem_store_ptr(data + length * 8, gc_retain_ref(value));
      length += 1;
      return length;
    }

    /** Sets the length, filling new slots with null. */
    public function __set_length(n:int):void {
      if (n < 0) { throw new RangeError("invalid array length " + n); }
      while (length < n) { pushHole(); }
      while (length > n) { length -= 1; var old:* = rawGet(length); if (__release(old)) { ref_free(old); } }
    }

    public function __get(index:int):* {
      if (uint(index) >= uint(length)) { return getOut(index); }
      return mem_load_ptr(data + index * 8);
    }

    private function getOut(index:int):* {
      if (index < 0) {
        var bag:PropertyBag = bagOf(this, false);
        if (bag != null) {
          var at:int = bag.find(String(index));
          if (at >= 0) { return bag.valueAt(at); }
        }
      }
      return undefined;
    }

    public function __hasNegative(index:int):Boolean {
      var bag:PropertyBag = bagOf(this, false);
      return bag != null && index < 0 && bag.has(String(index));
    }

    /** a[index] = value: a slot that exists is replaced in place, the rest goes through setSlow. */
    public function __set(index:int, value:*):void {
      if (uint(index) < uint(length)) {
        var old:* = mem_load_ptr(data + index * 8);
        mem_store_ptr(data + index * 8, gc_retain_ref(value));
        if (__release(old)) { ref_free(old); }
        return;
      }
      setSlow(index, value);
    }

    /** a[index] = number: the box of the slot is rewritten when nothing else holds it, so no new box is made. */
    public function __setNum(index:int, value:Number):void {
      if (uint(index) < uint(length)) {
        var old:int = mem_load_i32(data + index * 8);
        if (old != 0 && mem_load_i32(old) == 1112496177 && mem_load_i32(old + 4) == 0 && (mem_load_i32(old - 4) & -1610612737) == -2147483647) {
          mem_store_f64(old + 8, value);
          return;
        }
      }
      __set(index, value);
    }

    /** The element as a number, without taking a reference to it. */
    public function __getNum(index:int):Number {
      var p:int = 0;
      if (uint(index) < uint(length)) {
        p = mem_load_i32(data + index * 8);
        if (p != 0 && mem_load_i32(p) == 1112496177 && mem_load_i32(p + 4) <= 1) { return mem_load_f64(p + 8); }
      } else {
        var v:* = getOut(index);
        var n:Number = v;
        return n;
      }
      return anyToNumber(p);
    }

    private function setSlow(index:int, value:*):void {
      if (index < 0) { bagOf(this, true).set(String(index), value); return; }
      while (length <= index) { pushHole(); }
      var old:* = mem_load_ptr(data + index * 8);
      mem_store_ptr(data + index * 8, gc_retain_ref(value));
      if (__release(old)) { ref_free(old); }
    }

    /** Appends the values and returns the new length. */
    public function push(...args):int {
      var i:int = 0;
      while (i < args.length) { __push(args[i]); i += 1; }
      return length;
    }

    /** Removes and returns the last element (null when empty). */
    public function pop():* {
      if (length == 0) { return null; }
      length -= 1;
      return mem_load_ptr(data + length * 8);
    }

    /** Removes and returns the first element (null when empty). */
    public function shift():* {
      if (length == 0) { return null; }
      var first:* = rawGet(0);
      var i:int = 1;
      while (i < length) { rawSet(i - 1, rawGet(i)); i += 1; }
      length -= 1;
      return first;
    }

    /** Inserts the values at the start and returns the new length. */
    public function unshift(...args):int {
      var k:int = args.length;
      if (k == 0) { return length; }
      reserve(length + k);
      var i:int = length - 1;
      while (i >= 0) { rawSet(i + k, rawGet(i)); i -= 1; }
      i = 0;
      while (i < k) { rawSet(i, gc_retain_ref(args[i])); i += 1; }
      length += k;
      return length;
    }

    /** Reverses the order of the elements in place and returns this array. */
    public function reverse():Array {
      var i:int = 0;
      var j:int = length - 1;
      while (i < j) {
        var t:* = rawGet(i);
        rawSet(i, rawGet(j));
        rawSet(j, t);
        i += 1;
        j -= 1;
      }
      return this;
    }

    /** Joins the elements into a string, separated by `sep`. */
    public function join(sep:String = ","):String {
      var s:String = "";
      var i:int = 0;
      while (i < length) {
        if (i > 0) { s = s + sep; }
        var v:* = __get(i);
        if (v != null) { s = s + __str(v); }
        i += 1;
      }
      return s;
    }

    public function toString():String { return join(","); }

    /** Returns a copy of the elements from `start` up to (not including) `end`. */
    public function slice(startIndex:int = 0, endIndex:int = 16777215):Array {
      var s:int = startIndex;
      var e:int = endIndex;
      if (s < 0) { s += length; }
      if (e < 0) { e += length; }
      if (s < 0) { s = 0; }
      if (e > length) { e = length; }
      var out:Array = new Array();
      while (s < e) { out.__push(rawGet(s)); s += 1; }
      return out;
    }

    /** Returns a new array with this array's elements followed by the arguments (arrays are flattened one level). */
    public function concat(...args):Array {
      var out:Array = slice();
      var i:int = 0;
      while (i < args.length) {
        var a:* = args[i];
        if (a is Array) {
          var other:Array = a;
          var j:int = 0;
          while (j < other.length) { out.__push(other.__get(j)); j += 1; }
        } else {
          out.__push(a);
        }
        i += 1;
      }
      return out;
    }

    /** Removes `deleteCount` elements at `startIndex`, inserts `items` there, and returns the removed elements. */
    public function splice(startIndex:int, deleteCount:int = 16777215, ...items):Array {
      var s:int = startIndex;
      if (s < 0) { s += length; }
      if (s < 0) { s = 0; }
      if (s > length) { s = length; }
      var dc:int = deleteCount;
      if (dc < 0) { dc = 0; }
      if (dc > length - s) { dc = length - s; }
      var k:int = items.length;
      var removed:Array = new Array();
      var i:int = 0;
      while (i < dc) { removed.pushOwned(rawGet(s + i)); i += 1; }
      var newLen:int = length - dc + k;
      reserve(newLen);
      if (k < dc) {
        i = s + dc;
        while (i < length) { rawSet(i - dc + k, rawGet(i)); i += 1; }
      } else if (k > dc) {
        i = length - 1;
        while (i >= s + dc) { rawSet(i - dc + k, rawGet(i)); i -= 1; }
      }
      i = 0;
      while (i < k) { rawSet(s + i, gc_retain_ref(items[i])); i += 1; }
      length = newLen;
      return removed;
    }

    /** Index of the first element equal to `item` at or after `from`, or -1. */
    public function indexOf(item:*, from:int = 0):int {
      var i:int = from;
      if (i < 0) { i += length; }
      if (i < 0) { i = 0; }
      while (i < length) {
        if (value_equal(__get(i), item)) { return i; }
        i += 1;
      }
      return -1;
    }

    /** Index of the last element equal to `item`, or -1. */
    public function lastIndexOf(item:*, from:int = 2147483647):int {
      var i:int = from;
      if (i >= length) { i = length - 1; }
      while (i >= 0) {
        if (value_equal(__get(i), item)) { return i; }
        i -= 1;
      }
      return -1;
    }

    /** Calls `callback(element, index, array)` for each element. */
    public function forEach(callback:Function, thisObject:* = null):void {
      var i:int = 0;
      while (i < length) { callback(__get(i), i, this); i += 1; }
    }

    /** New array with the results of `callback(element, index, array)`. */
    public function map(callback:Function, thisObject:* = null):Array {
      var out:Array = new Array();
      var i:int = 0;
      while (i < length) { out.__push(callback(__get(i), i, this)); i += 1; }
      return out;
    }

    /** New array with the elements for which `callback(element, index, array)` is true. */
    public function filter(callback:Function, thisObject:* = null):Array {
      var out:Array = new Array();
      var i:int = 0;
      while (i < length) {
        var v:* = __get(i);
        if (callback(v, i, this)) { out.__push(v); }
        i += 1;
      }
      return out;
    }

    /** True when `callback` is true for at least one element. */
    public function some(callback:Function, thisObject:* = null):Boolean {
      var i:int = 0;
      while (i < length) {
        if (callback(__get(i), i, this)) { return true; }
        i += 1;
      }
      return false;
    }

    /** True when `callback` is true for every element. */
    public function every(callback:Function, thisObject:* = null):Boolean {
      var i:int = 0;
      while (i < length) {
        if (!callback(__get(i), i, this)) { return false; }
        i += 1;
      }
      return true;
    }

    private function compareValues(a:*, b:*, compare:Function, options:int):Number {
      var r:Number;
      if (compare != null) {
        r = compare(a, b);
      } else if ((options & 16) != 0) {
        r = Number(a) - Number(b);
      } else {
        var x:String = String(a);
        var y:String = String(b);
        if ((options & 1) != 0) { x = x.toLowerCase(); y = y.toLowerCase(); }
        if (x < y) { r = -1; } else if (x > y) { r = 1; } else { r = 0; }
      }
      if ((options & 2) != 0) { r = -r; }
      return r;
    }

    /**
     * Sorts in place. Pass a compare function `(a, b):Number` (negative when a goes first),
     * or a combination of the sort options.
     * @return this array
     */
    public function sort(compareOrOptions:* = null):Array {
      var compare:Function = null;
      var options:int = 0;
      if (compareOrOptions is Function) { compare = compareOrOptions; }
      else if (compareOrOptions != null) { options = compareOrOptions; }
      if (length < 2) { return this; }
      if (compare == null) { sortByKeys(options); return this; }
      var tmp:Array = new Array();
      tmp.__set_length(length);
      mergeSort(tmp, 0, length, compare, options);
      tmp.forget();
      return this;
    }

    /** The sort without a compare function: each element is turned into its key (text or number) once, and the positions are sorted by the keys. */
    private function sortByKeys(options:int):void {
      var n:int = length;
      var numeric:Boolean = (options & 16) != 0;
      var desc:Boolean = (options & 2) != 0;
      var nocase:Boolean = (options & 1) != 0;
      var keyN:Vector.<Number> = null;
      var keyS:Vector.<String> = null;
      var idx:Vector.<int> = new Vector.<int>(n, false);
      var i:int = 0;
      if (numeric) { keyN = new Vector.<Number>(n, false); } else { keyS = new Vector.<String>(n, false); }
      while (i < n) {
        idx[i] = i;
        if (numeric) { keyN[i] = Number(rawGet(i)); }
        else {
          var text:String = String(rawGet(i));
          keyS[i] = nocase ? text.toLowerCase() : text;
        }
        i += 1;
      }
      var tmp:Vector.<int> = new Vector.<int>(n, false);
      var src:Vector.<int> = idx;
      var dst:Vector.<int> = tmp;
      var width:int = 1;
      while (width < n) {
        var lo:int = 0;
        while (lo < n) {
          var mid:int = lo + width;
          if (mid > n) { mid = n; }
          var hi:int = lo + width * 2;
          if (hi > n) { hi = n; }
          var a:int = lo;
          var b:int = mid;
          var k:int = lo;
          while (a < mid && b < hi) {
            var ia:int = src[a];
            var ib:int = src[b];
            var second:Boolean;
            if (numeric) { second = desc ? keyN[ib] > keyN[ia] : keyN[ib] < keyN[ia]; }
            else { second = desc ? keyS[ib] > keyS[ia] : keyS[ib] < keyS[ia]; }
            if (second) { dst[k] = ib; b += 1; } else { dst[k] = ia; a += 1; }
            k += 1;
          }
          while (a < mid) { dst[k] = src[a]; a += 1; k += 1; }
          while (b < hi) { dst[k] = src[b]; b += 1; k += 1; }
          lo += width * 2;
        }
        var swap:Vector.<int> = src;
        src = dst;
        dst = swap;
        width *= 2;
      }
      var moved:Array = new Array();
      moved.__set_length(n);
      i = 0;
      while (i < n) { moved.rawSet(i, rawGet(src[i])); i += 1; }
      i = 0;
      while (i < n) { rawSet(i, moved.rawGet(i)); i += 1; }
      moved.forget();
    }

    /**
     * Sorts the elements by the value of one or more properties.
     * @param fieldName a property name, or an array of names compared in order
     * @param options sort options (NUMERIC, DESCENDING, CASEINSENSITIVE)
     */
    public function sortOn(fieldName:*, options:* = 0):Array {
      var names:Array;
      if (fieldName is Array) { names = fieldName; } else { names = [fieldName]; }
      var opt:int = 0;
      if (options is Number) { opt = options; }
      return sort(function(a:*, b:*):Number {
        var i:int = 0;
        while (i < names.length) {
          var x:* = __dynMember(a, String(names[i]));
          var y:* = __dynMember(b, String(names[i]));
          var r:Number = compareValues(x, y, null, opt);
          if (r != 0) { return r; }
          i += 1;
        }
        return 0;
      });
    }

    private function mergeSort(tmp:Array, lo:int, hi:int, compare:Function, options:int):void {
      if (hi - lo < 2) { return; }
      var mid:int = (lo + hi) >> 1;
      mergeSort(tmp, lo, mid, compare, options);
      mergeSort(tmp, mid, hi, compare, options);
      var i:int = lo;
      var j:int = mid;
      var k:int = lo;
      while (i < mid && j < hi) {
        if (compareValues(rawGet(j), rawGet(i), compare, options) < 0) { tmp.rawSet(k, rawGet(j)); j += 1; }
        else { tmp.rawSet(k, rawGet(i)); i += 1; }
        k += 1;
      }
      while (i < mid) { tmp.rawSet(k, rawGet(i)); i += 1; k += 1; }
      while (j < hi) { tmp.rawSet(k, rawGet(j)); j += 1; k += 1; }
      k = lo;
      while (k < hi) { rawSet(k, tmp.rawGet(k)); k += 1; }
    }

    /** Empties the array without releasing the elements: they were only borrowed from another array. */
    private function forget():void {
      length = 0;
    }

    public function dispose():void {
      var i:int = 0;
      while (i < length) {
        var b:* = mem_load_ptr(data + i * 8);
        if (__release(b)) { ref_free(b); }
        i += 1;
      }
      mem_free(data);
      length = 0;
      data = 0;
      cap = 0;
    }
  }
}
