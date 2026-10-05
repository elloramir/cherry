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
  /** Dynamic object: a bag of named properties, created by `{}` literals and `new Object()`. */
  public class Object {
    private var keys:Array;
    private var values:Array;

    public function Object() {
      keys = new Array();
      values = new Array();
    }

    /** Sets the property `key` (used by `o.key = v` and `o["key"] = v`). */
    public function __setKey(key:String, value:*):void {
      var i:int = 0;
      while (i < keys.length) {
        if (str_equal(keys[i], key)) { values[i] = value; return; }
        i += 1;
      }
      keys.__push(key);
      values.__push(value);
    }

    /** Reads the property `key`, or null. */
    public function __getKey(key:String):* {
      var i:int = 0;
      while (i < keys.length) {
        if (str_equal(keys[i], key)) { return values[i]; }
        i += 1;
      }
      return null;
    }

    /** True when the property exists. */
    public function hasKey(key:String):Boolean {
      var i:int = 0;
      while (i < keys.length) {
        if (str_equal(keys[i], key)) { return true; }
        i += 1;
      }
      return false;
    }

    /** Index access: o["name"] reads a property. */
    public function __get(key:*):* { return __getKey(String(key)); }

    /** Index access: o["name"] = v writes a property. */
    public function __set(key:*, value:*):void { __setKey(String(key), value); }

    /** Number of own properties. */
    public function __count():int { return keys.length; }

    /** Name of the i-th property. */
    public function __keyAt(i:int):String { return keys[i]; }

    /** Value of the i-th property. */
    public function __valueAt(i:int):* { return values[i]; }

    /** True when the property exists. */
    public function hasOwnProperty(key:String):Boolean { return hasKey(key); }

    /** Removes a property. */
    public function __delete(key:String):Boolean {
      var i:int = 0;
      while (i < keys.length) {
        if (str_equal(keys[i], key)) {
          keys.splice(i, 1);
          values.splice(i, 1);
          return true;
        }
        i += 1;
      }
      return false;
    }

    public function dispose():void {
      if (__release(keys)) { keys.dispose(); ref_free(keys); }
      if (__release(values)) { values.dispose(); ref_free(values); }
    }
  }
}
