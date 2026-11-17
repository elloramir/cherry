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

package cherry.lua {
  /** What the parser knows about the function it is reading: its locals in scope, the slots used, and the variables it takes from outside. */
  internal class LuaFuncState {
    public var parent:LuaFuncState;
    public var actives:Array = new Array();
    public var slots:int = 0;
    public var params:int = 0;
    public var isVararg:Boolean = false;
    public var ups:Array = new Array();

    public function LuaFuncState(parent:LuaFuncState) {
      this.parent = parent;
    }

    /** A new local `name`, in scope from now on; its slot. */
    public function declare(name:String):int {
      var slot:int = slots++;
      actives.push({ name: name, slot: slot });
      return slot;
    }

    /** The slot of the innermost local called `name`, or -1. */
    public function findLocal(name:String):int {
      for (var i:int = actives.length - 1; i >= 0; i--) {
        if (actives[i].name == name) { return actives[i].slot; }
      }
      return -1;
    }

    /** A variable taken from the enclosing function: its local `index` there, or its upvalue `index`. */
    public function addUp(name:String, fromLocal:Boolean, index:int):int {
      ups.push({ name: name, fromLocal: fromLocal, index: index });
      return ups.length - 1;
    }
  }
}
