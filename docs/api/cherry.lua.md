---
title: cherry.lua
parent: API Reference
nav_order: 11
---

# package `cherry.lua`

| Name | Kind | Summary |
|---|---|---|
| [Lua](#lua) | class | A Lua 5.3 interpreter written in Cherry: it runs the same on the desktop and on the web. |
| [LuaError](#luaerror) | class | A Lua error: a chunk that does not compile, a runtime failure, or a value raised by `error`. |
| [LuaFunction](#luafunction) | class | A function made by a Lua script: its code and the variables it closes over. |
| [LuaTable](#luatable) | class | A Lua table: a list part for the keys 1..n and a hash part for the rest. |

## Lua

```as
public class Lua
```

A Lua 5.3 interpreter written in Cherry: it runs the same on the desktop and on the web. Scripts, globals, calls into Lua and
Cherry functions that scripts can call.

The standard library has the base functions and `string`, `table`, `math` and a little of `os`. There are no `io`, `coroutine`,
`debug` or `package`, no `goto`, and numbers are doubles (there is no separate integer type; bitwise operators and `//` work on
their integer values).

<pre>
var lua:Lua = new Lua();
lua.register("scale", function(args:Array):* { return args[0] * 2; });
lua.run("function greet(n) return 'hello ' .. n .. scale(2) end");
trace(lua.call("greet", "world"));   // hello world4
</pre>

A value crosses over as null, a Boolean, a Number, a String, a LuaTable or a function (LuaFunction, or a Cherry Function that
takes the Array of arguments and answers a value, or an Array of values).

### Methods

#### Lua.globals

```as
public function get globals():LuaTable
```

The table of the globals.

#### Lua.run

```as
public function run(code:String, name:String = "chunk"):void
```

Runs a chunk of code; `name` is what its errors call it.

#### Lua.runFile

```as
public function runFile(path:String):void
```

Runs a script file.

#### Lua.compile

```as
public function compile(code:String, name:String = "chunk"):LuaFunction
```

Compiles a chunk into a function that can be called later.

#### Lua.set

```as
public function set(name:String, value:*):void
```

Sets a global.

#### Lua.get

```as
public function get(name:String):*
```

A global.

#### Lua.register

```as
public function register(name:String, fn:Function):void
```

Makes a Cherry function a global that scripts can call: it takes the Array of arguments and answers a value or an Array of values.

#### Lua.call

```as
public function call(name:String, ...args):*
```

Calls the global function `name` and answers its first result.

#### Lua.callFunction

```as
public function callFunction(fn:*, args:Array, name:String = "function"):Array
```

Calls a function value (a LuaFunction, a Function or a table with `__call`) and answers all its results as an Array.

#### Lua.toText

```as
public function toText(value:*):String
```

The text Lua gives a value (`tostring`).

#### Lua.dispose

```as
public function dispose():void
```

Frees what the globals hold.

#### constructor Lua

```as
public function Lua()
```

## LuaError

```as
public class LuaError extends Error
```

A Lua error: a chunk that does not compile, a runtime failure, or a value raised by `error`. `value` is what Lua sees (any
value), `message` its text; for a runtime failure it starts with the chunk name and the line.

### Properties

| Member | Description |
|---|---|
| `public var value:*` | The value the script raised (a string for the errors of the interpreter itself). |

### Methods

#### constructor LuaError

```as
public function LuaError(value:* = null, id:int = 0)
```

## LuaFunction

```as
public class LuaFunction
```

A function made by a Lua script: its code and the variables it closes over. Call it with `Lua.callFunction`.

### Methods

#### constructor LuaFunction

```as
public function LuaFunction(proto:LuaProto, ups:Array)
```

#### LuaFunction.source

```as
public function get source():String
```

Where it was defined: "chunk:line".

## LuaTable

```as
public class LuaTable
```

A Lua table: a list part for the keys 1..n and a hash part for the rest. Keys and values are the values of Lua (null, Boolean,
Number, String, LuaTable, LuaFunction or a native Function); a number with an integer value is the same key as that integer.

### Properties

| Member | Description |
|---|---|
| `public var meta:LuaTable` | The metatable, or null. |

### Methods

#### LuaTable.get

```as
public function get(key:*):*
```

The value at `key`, or null.

#### LuaTable.set

```as
public function set(key:*, value:*):void
```

Sets the value at `key`; null removes it.

#### LuaTable.length

```as
public function get length():int
```

The border: the count of the list part (what `#t` gives).

#### LuaTable.next

```as
public function next(key:*):Array
```

The pair after `key` as [key, value], starting with the first one for null; null at the end.

#### LuaTable.count

```as
public function get count():int
```

The count of keys that have a value.

#### LuaTable.toArray

```as
public function toArray():Array
```

The list part as an Array (1..n).

#### LuaTable.fromArray

```as
public static function fromArray(items:Array):LuaTable
```

A table whose list part is the items of `items`.

#### constructor LuaTable

```as
public function LuaTable()
```

