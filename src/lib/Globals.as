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
  import cherry.collections.Dictionary;

  /** True when `n` is NaN. */
  public function isNaN(n:Number):Boolean {
    return n != n;
  }

  /** True when `n` is neither NaN nor infinite. */
  public function isFinite(n:Number):Boolean {
    return n - n == 0;
  }

  /** Milliseconds elapsed since the program started. */
  public native function getTimer():int;

  /** Raised by compiled code when a member of a null reference is used. */
  public function __nullRef():void {
    throw new TypeError("Cannot access a property or method of a null object reference.");
  }

  /** Index read on an untyped (*) value: works for arrays, dictionaries and objects. */
  public function __dynGet(o:*, key:*):* {
    if (o is Array) { var a:Array = o; return a.__get(key); }
    if (o is Dictionary) { var d:Dictionary = o; return d.get(key); }
    if (o is Object) { var obj:Object = o; return obj.__getKey(String(key)); }
    return __reflect_get(o, String(key));
  }

  /** Index write on an untyped (*) value. */
  public function __dynSet(o:*, key:*, value:*):void {
    if (o is Array) { var a:Array = o; a.__set(key, value); return; }
    if (o is Dictionary) { var d:Dictionary = o; d.set(key, value); return; }
    if (o is Object) { var obj:Object = o; obj.__setKey(String(key), value); return; }
    var cname:String = String(key);
    if (__reflect_names(o).indexOf(cname) >= 0 && cname != "__dyn") { __reflect_set(o, cname, value); return; }
    var holder:* = __reflect_get(o, "__dyn");
    if (holder is Object) { var hb:Object = holder; hb.__setKey(cname, value); return; }
    var mk:Object = new Object();
    mk.__setKey(cname, value);
    __reflect_set(o, "__dyn", mk);
  }

  /** The `in` operator: true when `key` is an index or key of `o`. */
  public function __dynIn(o:*, key:*):Boolean {
    if (o is Array) { var a:Array = o; var i:int = key; return i >= 0 && i < a.length; }
    if (o is Dictionary) { var d:Dictionary = o; return d.has(key); }
    if (o is Object) { var obj:Object = o; return obj.hasKey(String(key)); }
    return false;
  }

  /** Keys of a collection, for for-in loops (array indices are numbers). */
  public function __keys(o:*):Array {
    var out:Array = new Array();
    if (o is Array) {
      var a:Array = o;
      var i:int = 0;
      while (i < a.length) { out.push(i); i += 1; }
    } else if (o is Dictionary) {
      var d:Dictionary = o;
      var j:int = 0;
      while (j < d.count) { out.push(d.keyAt(j)); j += 1; }
    } else if (o is Object) {
      var obj:Object = o;
      var k:int = 0;
      while (k < obj.__count()) { out.push(obj.__keyAt(k)); k += 1; }
    } else if (o != null) {
      var parts:Array = __reflect_names(o).split(",");
      var pi:int = 0;
      while (pi < parts.length) {
        var pn:String = String(parts[pi]);
        if (pn.length > 0 && str_slice(pn, 0, 2) != "__") { out.push(pn); }
        pi += 1;
      }
      var bag:* = __reflect_get(o, "__dyn");
      if (bag is Object) {
        var bo:Object = bag;
        var bk:int = 0;
        while (bk < bo.__count()) { out.push(bo.__keyAt(bk)); bk += 1; }
      }
    }
    return out;
  }

  /** Values of a collection, for for-each loops. */
  public function __values(o:*):Array {
    var out:Array = new Array();
    if (o is Array) {
      var a:Array = o;
      var i:int = 0;
      while (i < a.length) { out.push(a.__get(i)); i += 1; }
    } else if (o is Dictionary) {
      var d:Dictionary = o;
      var j:int = 0;
      while (j < d.count) { out.push(d.valueAt(j)); j += 1; }
    } else if (o is Object) {
      var obj:Object = o;
      var k:int = 0;
      while (k < obj.__count()) { out.push(obj.__valueAt(k)); k += 1; }
    } else if (o != null) {
      var fields:Array = __reflect_names(o).split(",");
      var f:int = 0;
      while (f < fields.length && String(fields[f]).length > 0) { out.push(__reflect_get(o, String(fields[f]))); f += 1; }
    }
    return out;
  }

  /** The `delete` operator on a property or element. */
  public function __dynDelete(o:*, key:*):Boolean {
    if (o is Array) { var a:Array = o; var i:int = key; if (i >= 0 && i < a.length) { a.__set(i, null); return true; } return false; }
    if (o is Dictionary) { var d:Dictionary = o; var had:Boolean = d.has(key); d.remove(key); return had; }
    if (o is Object) { var obj:Object = o; return obj.__delete(String(key)); }
    return false;
  }

  /** Function.apply: calls `f` with the elements of `args` (at most 10). */
  public function __apply(f:Function, args:*):* {
    var a:Array = args is Array ? args : new Array();
    var n:int = a.length;
    if (n == 0) { return f(); }
    if (n == 1) { return f(a[0]); }
    if (n == 2) { return f(a[0], a[1]); }
    if (n == 3) { return f(a[0], a[1], a[2]); }
    if (n == 4) { return f(a[0], a[1], a[2], a[3]); }
    if (n == 5) { return f(a[0], a[1], a[2], a[3], a[4]); }
    if (n == 6) { return f(a[0], a[1], a[2], a[3], a[4], a[5]); }
    if (n == 7) { return f(a[0], a[1], a[2], a[3], a[4], a[5], a[6]); }
    if (n == 8) { return f(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7]); }
    if (n == 9) { return f(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8]); }
    return f(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9]);
  }

  /** Property read on an untyped (*) value, by name. */
  public function __dynMember(o:*, name:String):* {
    if (o == null) { throw new TypeError("Cannot access a property or method of a null object reference."); }
    if (o is Array) {
      var a:Array = o;
      if (name == "length") { return a.length; }
      if (name == "index") { return a.index; }
      if (name == "input") { return a.input; }
      return null;
    }
    if (o is String) {
      var s:String = o;
      if (name == "length") { return s.length; }
      return null;
    }
    if (o is Object) { var obj:Object = o; return obj.__getKey(name); }
    if (o is Dictionary) { var d:Dictionary = o; if (name == "count") { return d.count; } return d.get(name); }
    var v:* = __reflect_get(o, name);
    if (v == null) {
      var bag:* = __reflect_get(o, "__dyn");
      if (bag is Object) { var bo:Object = bag; return bo.__getKey(name); }
    }
    return v;
  }

  /** Builds the ...rest array of a function value call: the arguments from `start` up to `argc`. */
  public function __rest(start:int, argc:int, a0:*, a1:*, a2:*, a3:*, a4:*, a5:*, a6:*, a7:*, a8:*, a9:*):Array {
    var out:Array = new Array();
    if (start <= 0 && argc > 0) { out.__push(a0); }
    if (start <= 1 && argc > 1) { out.__push(a1); }
    if (start <= 2 && argc > 2) { out.__push(a2); }
    if (start <= 3 && argc > 3) { out.__push(a3); }
    if (start <= 4 && argc > 4) { out.__push(a4); }
    if (start <= 5 && argc > 5) { out.__push(a5); }
    if (start <= 6 && argc > 6) { out.__push(a6); }
    if (start <= 7 && argc > 7) { out.__push(a7); }
    if (start <= 8 && argc > 8) { out.__push(a8); }
    if (start <= 9 && argc > 9) { out.__push(a9); }
    return out;
  }

  /** o.hasOwnProperty(name) for any value. */
  public function __hasOwn(o:*, key:*):Boolean {
    if (o == null) { return false; }
    if (o is Array) { var a:Array = o; var i:int = key; return i >= 0 && i < a.length; }
    if (o is Dictionary) { var d:Dictionary = o; return d.has(key); }
    if (o is Object) { var obj:Object = o; return obj.hasKey(String(key)); }
    var name:String = String(key);
    var names:Array = __reflect_names(o).split(",");
    if (names.indexOf(name) >= 0) { return true; }
    var bag:* = __reflect_get(o, "__dyn");
    if (bag is Object) { var bo:Object = bag; return bo.hasKey(name); }
    return false;
  }
}
