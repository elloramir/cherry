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
  import cherry.lua.Lua;
  import cherry.lua.LuaError;
  import cherry.lua.LuaTable;
  import cherry.test.Assert;

  public class Main { public function Main():void {
    var lua:Lua = new Lua();
    lua.runFile("tests/cherry/fixtures/lua/basics.lua");
    lua.runFile("tests/cherry/fixtures/lua/strings.lua");

    lua.run("function add(a, b) return a + b end; function greet(n) return 'hello ' .. n end; function nothing() end; box = {1, 2, name = 'n'}");
    Assert.eq("add", 42, lua.call("add", 2, 40));
    Assert.eq("greet", "hello world", lua.call("greet", "world"));
    Assert.isNull("no result", lua.call("nothing"));
    var box:LuaTable = lua.get("box");
    Assert.eq("table list", 2, box.length);
    Assert.eq("table field", "n", box.get("name"));
    lua.set("x", 1.5);
    lua.set("flag", true);
    lua.run("y = x * 2; z = not flag");
    Assert.eq("number", 3, lua.get("y"));
    Assert.isFalse("boolean", lua.get("z"));
    Assert.isNull("missing", lua.get("missing"));
    lua.register("twice", function(args:Array):* { return args[0] * 2; });
    lua.register("pair", function(args:Array):* { return [1, "two"]; });
    lua.run("a, b = pair(); r = twice(21)");
    Assert.eq("register", 42, lua.get("r"));
    Assert.eq("multiple results", "two", lua.get("b"));
    lua.set("list", LuaTable.fromArray([1, 2, 3]));
    lua.run("sum = 0; for _, v in ipairs(list) do sum = sum + v end");
    Assert.eq("table in", 6, lua.get("sum"));

    Assert.throws("runtime error", "LuaError: script:1: boom", function():void { lua.run("error('boom')", "script"); });
    Assert.throws("syntax error", "LuaError: chunk:1: unexpected symbol near '='", function():void { lua.run("x = = 1"); });
    Assert.throws("bad argument", "ArgumentError", function():void { lua.call("add", 1, {}); });
    Assert.throws("not a function", "LuaError: attempt to call a nil value", function():void { lua.call("missing"); });
    Assert.eq("still usable", 2, lua.call("add", 1, 1));
    trace("ok");
  } }
}
