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
   * The string primitives. A String is a pointer to NUL-terminated UTF-8 bytes; everything here is
   * built on byte loads and stores, so the host only has to provide memory.
   */

  /** Length in bytes: strings are [length:u32][refs:u32][bytes][NUL] and a reference points at the bytes. */
  internal function strLen(s:String):int {
    var p:int = __str_addr(s);
    if (p == 0) { return 0; }
    return mem_load_i32(p - 8);
  }

  /** A new string of `n` bytes whose contents the caller fills in; returns the address of the bytes. */
  internal function strAlloc(n:int):int {
    var p:int = mem_alloc(n + 9) + 8;
    mem_store_i32(p - 8, n);
    mem_store_i32(p - 4, 3221225472);
    mem_store_u8(p + n, 0);
    return p;
  }

  /** A new string made of `n` bytes starting at address `src`. */
  internal function strCopy(src:int, n:int):String {
    var p:int = strAlloc(n);
    mem_copy(p, src, n);
    return __addr_str(p);
  }

  /** a + b; null prints as "null". */
  public function __strConcat(a:String, b:String):String {
    var pa:int = __str_addr(a);
    var pb:int = __str_addr(b);
    var la:int = pa == 0 ? 4 : strLen(a);
    var lb:int = pb == 0 ? 4 : strLen(b);
    var p:int = strAlloc(la + lb);
    if (pa == 0) { strWriteNull(p); } else { mem_copy(p, pa, la); }
    if (pb == 0) { strWriteNull(p + la); } else { mem_copy(p + la, pb, lb); }
    return __addr_str(p);
  }

  internal function strWriteNull(p:int):void {
    mem_store_u8(p, 110);
    mem_store_u8(p + 1, 117);
    mem_store_u8(p + 2, 108);
    mem_store_u8(p + 3, 108);
  }

  /** Same text (two nulls are equal; a null and a string are not). */
  public function __strEqual(a:String, b:String):Boolean {
    var pa:int = __str_addr(a);
    var pb:int = __str_addr(b);
    if (pa == 0 || pb == 0) { return pa == pb; }
    return __strCompare(a, b) == 0;
  }

  /** Byte order: negative, zero or positive. */
  public function __strCompare(a:String, b:String):int {
    var pa:int = __str_addr(a);
    var pb:int = __str_addr(b);
    var i:int = 0;
    while (true) {
      var ca:int = mem_load_u8(pa + i);
      var cb:int = mem_load_u8(pb + i);
      if (ca != cb) { return ca - cb; }
      if (ca == 0) { return 0; }
      i += 1;
    }
    return 0;
  }

  internal function strCharAt(s:String, index:Number):String {
    var n:int = strLen(s);
    if (index < 0 || index >= n) { return ""; }
    return strCopy(__str_addr(s) + index, 1);
  }

  internal function strCharCodeAt(s:String, index:Number):int {
    if (index < 0 || index >= strLen(s)) { return -1; }
    return mem_load_u8(__str_addr(s) + index);
  }

  /** Index of the first occurrence of `sub`, or -1. */
  internal function strFind(s:String, sub:String):int {
    var n:int = strLen(s);
    var m:int = strLen(sub);
    var ps:int = __str_addr(s);
    var pm:int = __str_addr(sub);
    var i:int = 0;
    while (i + m <= n) {
      var j:int = 0;
      while (j < m && mem_load_u8(ps + i + j) == mem_load_u8(pm + j)) { j += 1; }
      if (j == m) { return i; }
      i += 1;
    }
    return -1;
  }

  internal function strSubstr(s:String, start:Number, length:Number):String {
    var n:Number = strLen(s);
    var ln:Number = length;
    if (start < 0) { return ""; }
    if (ln < 0 || start + ln > n) { ln = n - start; }
    if (ln < 0) { ln = 0; }
    return strCopy(__str_addr(s) + start, ln);
  }

  internal function strSubstring(s:String, start:Number, end:Number):String {
    var n:Number = strLen(s);
    var a:Number = start;
    var b:Number = end;
    if (b < 0) { b = n; }
    if (a < 0) { a = 0; }
    if (b > n) { b = n; }
    if (b < a) { var t:Number = a; a = b; b = t; }
    return strCopy(__str_addr(s) + a, b - a);
  }

  internal function strCase(s:String, upper:Boolean):String {
    var n:int = strLen(s);
    var src:int = __str_addr(s);
    var p:int = strAlloc(n);
    var i:int = 0;
    while (i < n) {
      var c:int = mem_load_u8(src + i);
      if (upper) { if (c >= 97 && c <= 122) { c -= 32; } }
      else { if (c >= 65 && c <= 90) { c += 32; } }
      mem_store_u8(p + i, c);
      i += 1;
    }
    return __addr_str(p);
  }

  internal function strIsSpace(c:int):Boolean {
    return c == 32 || (c >= 9 && c <= 13);
  }

  internal function strTrim(s:String):String {
    var src:int = __str_addr(s);
    var a:int = 0;
    var b:int = strLen(s);
    while (a < b && strIsSpace(mem_load_u8(src + a))) { a += 1; }
    while (b > a && strIsSpace(mem_load_u8(src + b - 1))) { b -= 1; }
    return strCopy(src + a, b - a);
  }

  /** The UTF-8 text of one UTF-16 code unit. */
  internal function strFromCode(code:Number):String {
    var cp:int = int(code) & 65535;
    var p:int;
    if (cp < 128) {
      p = strAlloc(1);
      mem_store_u8(p, cp);
    } else if (cp < 2048) {
      p = strAlloc(2);
      mem_store_u8(p, 192 | (cp >> 6));
      mem_store_u8(p + 1, 128 | (cp & 63));
    } else {
      p = strAlloc(3);
      mem_store_u8(p, 224 | (cp >> 12));
      mem_store_u8(p + 1, 128 | ((cp >> 6) & 63));
      mem_store_u8(p + 2, 128 | (cp & 63));
    }
    return __addr_str(p);
  }

  internal function strFromByte(code:Number):String {
    var p:int = strAlloc(1);
    mem_store_u8(p, int(code) & 255);
    return __addr_str(p);
  }
}
