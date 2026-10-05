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
   * The root of every class. Instances can also carry properties added at run time
   * (`o.name = value`, `o["name"]`), which is what `{}` literals and `new Object()` use.
   */
  public dynamic class Object {
    /** The properties added at run time. */
    public var __dyn:PropertyBag;

    /** "[object ClassName]"; classes override it. */
    public function toString():String {
      return "[object " + __className(this) + "]";
    }

    /** True when the object has its own property called `name`. */
    public function hasOwnProperty(name:*):Boolean {
      return __hasOwn(this, name);
    }

    /** The object itself. */
    public function valueOf():Object {
      return this;
    }
  }
}
