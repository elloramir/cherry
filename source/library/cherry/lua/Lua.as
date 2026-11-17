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
  import cherry.fs.FS;

  /**
   * A Lua 5.3 interpreter written in Cherry: it runs the same on the desktop and on the web. Scripts, globals, calls into Lua and
   * Cherry functions that scripts can call.
   *
   * The standard library has the base functions and `string`, `table`, `math` and a little of `os`. There are no `io`, `coroutine`,
   * `debug` or `package`, no `goto`, and numbers are doubles (there is no separate integer type; bitwise operators and `//` work on
   * their integer values).
   *
   * <pre>
   * var lua:Lua = new Lua();
   * lua.register("scale", function(args:Array):* { return args[0] * 2; });
   * lua.run("function greet(n) return 'hello ' .. n .. scale(2) end");
   * trace(lua.call("greet", "world"));   // hello world4
   * </pre>
   *
   * A value crosses over as null, a Boolean, a Number, a String, a LuaTable or a function (LuaFunction, or a Cherry Function that
   * takes the Array of arguments and answers a value, or an Array of values).
   */
  public class Lua {
    private var vm:LuaVM = new LuaVM();

    /** The table of the globals. */
    public function get globals():LuaTable { return vm.globals; }

    /** Runs a chunk of code; `name` is what its errors call it. */
    public function run(code:String, name:String = "chunk"):void {
      execute(vm.parse(code, name), []);
    }

    /** Runs a script file. */
    public function runFile(path:String):void {
      run(FS.readText(path), path);
    }

    /** Compiles a chunk into a function that can be called later. */
    public function compile(code:String, name:String = "chunk"):LuaFunction {
      return vm.parse(code, name);
    }

    /** Sets a global. */
    public function set(name:String, value:*):void {
      check(value);
      vm.globals.set(name, value);
    }

    /** A global. */
    public function get(name:String):* {
      return vm.globals.get(name);
    }

    /** Makes a Cherry function a global that scripts can call: it takes the Array of arguments and answers a value or an Array of values. */
    public function register(name:String, fn:Function):void {
      vm.globals.set(name, fn);
    }

    /** Calls the global function `name` and answers its first result. */
    public function call(name:String, ...args):* {
      return LuaVM.first(callFunction(vm.globals.get(name), args, name));
    }

    /** Calls a function value (a LuaFunction, a Function or a table with `__call`) and answers all its results as an Array. */
    public function callFunction(fn:*, args:Array, name:String = "function"):Array {
      if (!(fn is LuaFunction || fn is Function || vm.meta(fn, "__call") != null)) {
        throw new LuaError("attempt to call a " + LuaVM.typeName(fn) + " value (global '" + name + "')");
      }
      for (var i:int = 0; i < args.length; i++) { check(args[i]); }
      var d:int = vm.callDepth;
      try {
        return vm.call(fn, args);
      } catch (e:*) {
        vm.callDepth = d;
        throw e;
      }
      return null;
    }

    /** The text Lua gives a value (`tostring`). */
    public function toText(value:*):String { return vm.tostr(value); }

    /** Frees what the globals hold. */
    public function dispose():void {
      vm = new LuaVM();
    }

    private function execute(fn:LuaFunction, args:Array):void {
      callFunction(fn, args);
    }

    private function check(v:*):void {
      if (v == null || v is Boolean || v is Number || v is String || v is LuaTable || v is LuaFunction || v is Function) { return; }
      throw new ArgumentError("Lua takes null, Boolean, Number, String, LuaTable and functions, not " + v);
    }
  }
}
