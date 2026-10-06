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

  /*
   * Property access on values whose class is not known when the program is compiled:
   * `x.name`, `x[key]`, `key in x`, `delete x.name` where x is untyped (*), plus for-in.
   * Fields of a class are found by name; anything else lives in the object's property bag.
   */

  /** The property bag of an object (the field `__dyn` of Object is the first field of every class). */
  internal function bagOf(o:*, create:Boolean):PropertyBag {
    if (box_tag(o) != 3) { return null; }
    var a:int = __any_addr(o);
    var b:* = mem_load_ptr(a + 12);
    if (b != null) { return PropertyBag(b); }
    if (!create) { return null; }
    var nb:PropertyBag = new PropertyBag();
    mem_store_ptr(a + 12, gc_retain_ref(nb));
    mem_store_i32(a, 1);
    return nb;
  }

  /** True for an instance of a class that was not declared dynamic: no property can be added to it or taken from it. */
  internal function sealed(o:*):Boolean {
    return box_tag(o) == 3 && !__isDynamic(o);
  }

  /** What the class of the value says about a property: 1 it exists, 2 it has a getter and no setter, 4 a setter and no getter, 8 it is public. */
  internal function flagsOf(o:*, name:String):int {
    if (name == "__dyn") { return 0; }
    return __reflect_flags(o, name);
  }

  internal function hasField(o:*, name:String):Boolean {
    return (flagsOf(o, name) & 1) != 0;
  }

  /** Whether the property has a getter and no setter ("-") or a setter and no getter ("+"). */
  internal function accessOnly(o:*, mark:String, name:String):Boolean {
    var f:int = flagsOf(o, name);
    return mark == "-" ? (f & 2) != 0 : (f & 4) != 0;
  }

  /** Whether the property exists and is not public: a program in another package cannot see it. */
  internal function internalOnly(o:*, name:String):Boolean {
    var f:int = flagsOf(o, name);
    return (f & 1) != 0 && (f & 8) == 0;
  }

  /** Object(value): the value itself, a new object when there is none. */
  public function __toObject(v:*):* {
    if (v == null) { return new Object(); }
    return v;
  }

  /** A method of an untyped value was called with fewer arguments than it needs. */
  public function __argCountError(name:String, expected:int, got:int):void {
    throw new ArgumentError("Error #1063: Argument count mismatch on " + name + "(). Expected " + expected + ", got " + got + ".", 1063);
  }

  /** a + b when one side is untyped: text when either is a string, a sum otherwise. */
  public function __dynAdd(a:*, b:*):* {
    if (a is String || b is String) {
      var sa:String = String(a);
      var sb:String = String(b);
      return sa + sb;
    }
    var x:Number = a;
    var y:Number = b;
    return x + y;
  }

  /** a op b on untyped values, numerically; op is the index of the operator in "- * / % & | ^ << >> >>>". */
  public function __dynOp(a:*, b:*, op:int):* {
    var x:Number = a;
    var y:Number = b;
    switch (op) {
      case 0: return x - y;
      case 1: return x * y;
      case 2: return x / y;
      case 3: return x % y;
      case 4: return int(x) & int(y);
      case 5: return int(x) | int(y);
      case 6: return int(x) ^ int(y);
      case 7: return int(x) << int(y);
      case 8: return int(x) >> int(y);
    }
    return uint(x) >>> (int(y) & 31);
  }

  /** x[key] on an untyped value. */
  public function __dynGet(o:*, key:*):* {
    if (o is Array) { var a:Array = o; return a.__get(key); }
    if (o is Dictionary) { var d:Dictionary = o; return d.get(key); }
    return __dynMember(o, String(key));
  }

  internal var objectId:int = 0;

  /** The property bag of an instance of Object itself (it has no fields, so the bag is all there is), or null for any other value. */
  internal function plainBag(o:*, create:Boolean):PropertyBag {
    if (box_tag(o) != 3) { return null; }
    var a:int = __any_addr(o);
    if (objectId == 0) {
      var probe:Object = new Object();
      objectId = mem_load_i32(__any_addr(probe) + 4);
    }
    if (mem_load_i32(a + 4) != objectId) { return null; }
    var b:* = mem_load_ptr(a + 12);
    if (b != null) { return PropertyBag(b); }
    if (!create) { return null; }
    var nb:PropertyBag = new PropertyBag();
    mem_store_ptr(a + 12, gc_retain_ref(nb));
    mem_store_i32(a, 1);
    return nb;
  }

  /** x.name = value on an untyped value. */
  public function __dynSetName(o:*, name:String, value:*):void {
    var bag:PropertyBag = plainBag(o, true);
    if (bag != null) { bag.set(name, value); return; }
    __dynSet(o, name, value);
  }

  /** x.name = value, written in another package than the declaration of an internal property of that name. */
  public function __dynSetNameOut(o:*, name:String, value:*):void {
    __dynSetOut(o, name, value);
  }

  /** x[key] = value on an untyped value. */
  public function __dynSet(o:*, key:*, value:*):void {
    if (o is Array) { var a:Array = o; a.__set(key, value); return; }
    if (o is Dictionary) { var d:Dictionary = o; d.set(key, value); return; }
    var name:String = String(key);
    var bag:PropertyBag = bagOf(o, false);
    if (bag != null && bag.replace(name, value)) { return; }
    if (accessOnly(o, "-", name)) { throw new ReferenceError("Error #1074: Illegal write to read-only property " + name + " on " + __className(o) + ".", 1074); }
    if (hasField(o, name)) { __reflect_set(o, name, value); return; }
    if (sealed(o)) { throw new ReferenceError("Error #1056: Cannot create property " + name + " on " + __className(o) + ".", 1056); }
    bagOf(o, true).set(name, value);
  }

  /** Of the names an access may stand for (a plain name and the ones of the open namespaces) the first the object has. */
  internal function pickName(o:*, names:String):String {
    var all:Array = names.split(",");
    var i:int = 0;
    while (i < all.length) {
      var n:String = String(all[i]);
      if (hasField(o, n) || __reflect_get(o, n) != null) { return n; }
      i += 1;
    }
    return String(all[0]);
  }

  /** x.name on an untyped value, written in another package than the declaration of an internal property of that name. */
  public function __dynMemberOut(o:*, name:String):* {
    if (o != null && internalOnly(o, name)) {
      throw new ReferenceError("Error #1069: Property " + name + " not found on " + __className(o) + " and there is no default value.", 1069);
    }
    return __dynMember(o, name);
  }

  /** x.name = value, written in another package than the declaration of an internal property of that name. */
  public function __dynSetOut(o:*, key:*, value:*):void {
    if (o != null && internalOnly(o, String(key))) {
      throw new ReferenceError("Error #1056: Cannot create property " + key + " on " + __className(o) + ".", 1056);
    }
    __dynSet(o, key, value);
  }

  /** x.name on an untyped value. */
  public function __dynMember(o:*, name:String):* {
    if (o == null) { throw new TypeError("Cannot access a property or method of a null object reference."); }
    var plain:PropertyBag = plainBag(o, false);
    if (plain != null) {
      var at:int = plain.find(name);
      if (at >= 0) { return plain.valueAt(at); }
    }
    var bag:PropertyBag = bagOf(o, false);
    if (bag != null && bag.has(name)) { return bag.get(name); }
    if (name.indexOf(",") >= 0) { return __dynMember(o, pickName(o, name)); }
    if (o is Array) {
      var a:Array = o;
      if (name == "length") { return a.length; }
      if (name == "index") { return a.index; }
      if (name == "input") { return a.input; }
      return __reflect_get(o, name);
    }
    if (o is String) { return name == "length" ? String(o).length : null; }
    if (o is Dictionary) { var d:Dictionary = o; return name == "count" ? d.count : d.get(name); }
    if (accessOnly(o, "+", name)) { throw new ReferenceError("Error #1077: Illegal read of write-only property " + name + " on " + __className(o) + ".", 1077); }
    var v:* = __reflect_get(o, name);
    if (v != null) { return v; }
    if (sealed(o) && !hasField(o, name)) {
      throw new ReferenceError("Error #1069: Property " + name + " not found on " + __className(o) + " and there is no default value.", 1069);
    }
    return undefined;
  }

  /** key in x */
  public function __dynIn(o:*, key:*):Boolean {
    if (o is Array) { var a:Array = o; var i:int = key; return (i >= 0 && i < a.length) || a.__hasNegative(i); }
    if (o is Dictionary) { var d:Dictionary = o; return d.has(key); }
    return __hasOwn(o, key);
  }

  /** delete x[key] */
  public function __dynDelete(o:*, key:*):Boolean {
    if (o is Array) { var a:Array = o; var i:int = key; if (i >= 0 && i < a.length) { a.__set(i, undefined); } if (i < 0) { var nb:PropertyBag = bagOf(a, false); if (nb != null) { nb.remove(String(i)); } } return true; }
    if (o is Dictionary) { var d:Dictionary = o; d.remove(key); return true; }
    if (sealed(o) || hasField(o, String(key))) { return false; }
    var bag:PropertyBag = bagOf(o, false);
    if (bag != null) { bag.remove(String(key)); }
    return true;
  }

  /** x.hasOwnProperty(key) */
  public function __hasOwn(o:*, key:*):Boolean {
    if (o == null) { return false; }
    if (o is Array) { var a:Array = o; var i:int = key; return i >= 0 && i < a.length; }
    if (o is Dictionary) { var d:Dictionary = o; return d.has(key); }
    var name:String = String(key);
    if (hasField(o, name)) { return true; }
    var bag:PropertyBag = bagOf(o, false);
    return bag != null && bag.has(name);
  }

  /** The keys for a for-in loop (array indices are numbers). */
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
    } else if (o != null) {
      var names:Array = __reflect_names(o).split(",");
      var k:int = 0;
      while (k < names.length) {
        var n:String = String(names[k]);
        if (n.length > 0 && n.slice(0, 2) != "__") { out.push(n); }
        k += 1;
      }
      var bag:PropertyBag = bagOf(o, false);
      if (bag != null) {
        var b:int = 0;
        while (b < bag.count) { out.push(bag.keyAt(b)); b += 1; }
      }
    }
    return out;
  }

  /** The values for a for-each loop. */
  public function __values(o:*):Array {
    var keys:Array = __keys(o);
    var out:Array = new Array();
    var i:int = 0;
    while (i < keys.length) {
      if (o is Array) { out.push(Array(o).__get(keys[i])); }
      else if (o is Dictionary) { out.push(Dictionary(o).valueAt(i)); }
      else { out.push(__dynMember(o, String(keys[i]))); }
      i += 1;
    }
    return out;
  }
}
