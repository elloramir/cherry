---
title: Overview
nav_order: 3
---

# Overview
{: .no_toc }

Cherry is a statically typed, class based language: ActionScript 3 with its own runtime and standard library, compiled to WebAssembly.
This page walks through the language from the top. If you know AS3, JavaScript or any C-family language you can skim it;
the library is in the [API reference](api/).

1. TOC
{:toc}

## Hello, World

```as
package {
  public class Main {
    public function Main() {
      trace("Hello, Cherry!");
    }
  }
}
```

```console
$ cherry run hello.as
Hello, Cherry!
```

The program starts in the constructor of the top-level class `Main`, which every program must declare. `trace` prints its arguments
separated by spaces. A file is a `package` block holding classes, interfaces and functions; semicolons are optional at the end of a line.

## Comments

```as
// a line comment
/* a block
   comment */

/** A doc comment: the comment right above a declaration is its documentation. */
public function area(w:Number, h:Number):Number { return w * h; }
```

`cherry doc` reads the comment above every class, member and function and writes the [API reference](api/) from them.

## Packages and imports

Code lives in packages. The package with no name, `package { ... }`, is the **top level**: everything in it is visible everywhere without an import,
exactly like the AS3 built-ins. That is where `Array`, `Vector`, `Object`, `String`, `Math`, `Date`, `RegExp`, `JSON`, `Error` and `trace` live.
Anything else needs an `import`, or its full name:

```as
package game {
  public class Score { public var value:int = 0; }
}

package {
  import cherry.math.Vec2;
  import cherry.collections.*;
  import game.Score;

  public class Main {
    public function Main() {
      var v:Vec2 = new Vec2(3, 4);
      var s:Score = new Score();
      var d:Dictionary = new Dictionary();
      var r:cherry.math.Rect = new cherry.math.Rect(0, 0, 10, 10);   // full name, no import
      trace(v.length(), s.value, r.width);
    }
  }
}
```

```console
5 0 10
```

Two packages may declare classes with the same name; a package sees its own classes first, then its imports, then the top level.
Forgetting an import is a compile error that names the import you probably want.

### Several files {#several-files}

`cherry run game.as` compiles that one file. To split a program over files, put them in a folder and run the folder: `cherry run game/` compiles
`game/Main.as`, and the folder is the root of the packages. An `import` loads the file it names:

```text
game/
  Main.as            import geo.Point;  import util.*;
  geo/Point.as       package geo { public class Point { ... } }
  util/Sum.as        package util { public class Sum { ... } }
  Helper.as          a class of the top level used by Main: no import needed
```

* `import a.b.C;` loads `a/b/C.as`, and `import a.b.*;` loads the `.as` files directly inside `a/b/`.
* The classes of one package see each other without imports, as in AS3: a file of `geo/` that uses `Dist` loads `geo/Dist.as`. The same goes for the top-level
  classes next to `Main.as`. A file is loaded only when its name is used, so an unused neighbor is never compiled.
* `-I other/dir:more/dirs` adds folders to search for imported packages.
* A missing file is a compile error that names the file it looked for. An error inside an imported file points to that file and line.
* A local file named like a built-in class (`Date.as`, for instance) is ignored with a warning: the standard library wins.

## Variables and constants

```as
var count:int = 3;
var name:String = "cherry";
var ratio:Number;            // declared without a value: 0 for numbers, false, null otherwise, undefined for *
var anything:* = 5;          // untyped: holds any value
const LIMIT:int = 100;       // cannot be assigned again
var a:int = 1, b:int = 2;
```

`var` is function scoped, not block scoped: a variable declared inside a loop is the same variable after the loop, and closures created in a
loop share it (see [Closures](#closures)). Types are written after the name. A declaration with no type is untyped (`*`).

## Basic types

| Type | Values |
|---|---|
| `Number` | 64-bit floating point: `3.14`, `1e-3`, `0xFF`, `NaN`, `Infinity` |
| `int` | 32-bit signed integer |
| `uint` | 32-bit unsigned integer |
| `Boolean` | `true`, `false` |
| `String` | text, `"double"` or `'single'` quotes |
| `*` | any value |
| `null` | no object (there is no separate `undefined`) |

`int` and `uint` wrap: assigning outside the range or using `++` past the limit wraps around to 32 bits, and `int()`/`uint()` truncate.

```as
var i:int = 2147483647;
i++;
trace(i);                    // -2147483648
var u:uint = 0;
u--;
trace(u);                    // 4294967295
trace(int(3.9), int(-3.9));  // 3 -3
trace(7 / 2, int(7 / 2));    // 3.5 3
```

### Conversions

Conversions are written like calls. Assigning to a typed variable converts numbers; objects need an explicit cast.

```as
trace(Number("3.5") + 1);    // 4.5
trace(int("42"), uint("7"));
trace(String(12) + "!");     // 12!
trace(Boolean(""), Boolean("0"), Boolean(0));   // false true false
trace(parseInt("0x1F"), parseInt("101", 2), parseFloat("2.5e1x"));   // 31 5 25
trace(isNaN(Number("abc")));   // true
```

### Operators

| | |
|---|---|
| arithmetic | `+ - * / %` and unary `- +` |
| bitwise (32-bit) | `& \| ^ ~ << >> >>>` |
| comparison | `== != < > <= >=`, strict `=== !==` |
| logical | `&& \|\| !` (they return one of their operands) |
| assignment | `= += -= *= /= %= <<= >>= >>>= &= \|= ^=`, `++` `--` |
| other | `?:`  `,`  `typeof`  `delete`  `in`  `is`  `as`  `new` |

`+` concatenates when either side is a string. `==` on strings compares the text. `&&` and `||` stop early and give back an operand,
so `var label:String = title || "untitled"` works.

```as
trace(1 + 2 + "3");          // 33
trace("3" * "4");            // 12
trace(5 % 3, -5 % 3, 6 >> 1, -1 >>> 28, 5 & 3, 5 | 3, 5 ^ 3);   // 2 -2 3 15 1 7 6
trace(typeof 1, typeof "a", typeof true, typeof null);           // number string boolean object
```

## Control flow

### if, switch

```as
var n:int = 2;
if (n > 1) trace("big"); else trace("small");

switch (n) {
  case 1: trace("one");
  case 2: trace("two");      // no break: falls through
  case 3: trace("three"); break;
  default: trace("other");
}
```

```console
big
two
three
```

`switch` compares with `===`; it works on numbers and strings, and cases fall through until a `break`.

### Loops

```as
for (var i:int = 0; i < 3; i++) trace(i);

var k:int = 0;
while (k < 3) { k++; }
do { k--; } while (k > 0);

for (var key:String in {a: 1, b: 2}) trace(key);   // a b
for each (var item:int in [10, 20]) trace(item);   // 10 20
```

`for in` walks the keys (an array's indices, an object's property names); `for each` walks the values.
`break` and `continue` work in every loop, and a label lets them leave an outer one:

```as
outer: for (var x:int = 0; x < 4; x++) {
  for (var y:int = 0; y < 4; y++) {
    if (y == 2) continue outer;
    if (x == 3) break outer;
  }
}
```

## Functions

```as
function add(a:int, b:int = 10):int { return a + b; }
trace(add(1), add(1, 2));    // 11 3
```

Parameters can have default values (any expression without side effects on the parameters) and a function may end with a rest parameter that
collects the remaining arguments into an `Array`. Functions without parameters can read `arguments`.

```as
function sum(...values):Number {
  var total:Number = 0;
  for each (var v:Number in values) total += v;
  return total;
}
trace(sum(1, 2, 3), sum());  // 6 0

function count() { return arguments.length; }
trace(count("a", "b"));      // 2
```

Functions can be declared inside functions. A function with no `return` returns `null`; `void` marks one that never returns a value.

### Function values and closures {#closures}

A function is a value of type `Function`. A function expression captures the variables of the scope it is written in **by reference**:

```as
var counter:int = 0;
var next:Function = function():int { return ++counter; };
next();
next();
trace(counter);              // 2

function makeAdder(k:int):Function {
  return function(x:int):int { return x + k; };
}
var add5:Function = makeAdder(5);
trace(add5(10), makeAdder(1)(1));   // 15 2
```

Because `var` is function scoped, closures made in a loop share the loop variable. Copy it into a function if each closure needs its own value.

```as
var fs:Array = [];
for (var i:int = 0; i < 3; i++) { fs.push(function():int { return i; }); }
trace(fs[0](), fs[2]());     // 3 3

function capture(v:int):Function { return function():int { return v; }; }
for (var j:int = 0; j < 3; j++) { fs[j] = capture(j); }
trace(fs[0](), fs[2]());     // 0 2
```

`call` and `apply` invoke a function value with explicit arguments, and methods can be passed around: `var f:Function = obj.update;`
keeps `obj` as `this`. A function value takes at most ten arguments.

```as
var max3:Function = function(a:int, b:int, c:int):int { return Math.max(a, b, c); };
trace(max3.call(null, 1, 5, 2), max3.apply(null, [4, 9, 3]));   // 5 9
```

## Classes

```as
package {
  public class Animal {
    public static var count:int = 0;       // one value shared by every Animal
    protected var _name:String;
    private var legs:int;

    public function Animal(name:String, legs:int = 4) {
      _name = name;
      this.legs = legs;
      count++;
    }

    public function get name():String { return _name; }   // read as animal.name
    public function describe():String { return _name + " has " + legs + " legs"; }
    public function toString():String { return "Animal(" + _name + ")"; }
  }

  public class Bird extends Animal {
    public function Bird(name:String) { super(name, 2); }
    override public function describe():String { return super.describe() + " and wings"; }
  }

  public class Main {
    public function Main() {
      var pets:Array = [new Animal("dog"), new Bird("owl")];
      for each (var p:Animal in pets) trace(p.describe());
      trace(pets[1], Animal.count);
    }
  }
}
```

```console
dog has 4 legs
owl has 2 legs and wings
Animal(owl) 2
```

* Members are `public`, `protected` (class and subclasses), `private`, or `internal` (the package). `static` members belong to the class.
* Field initializers run first, then the constructor body; `super()` is called for you when you do not call it.
* `get`/`set` pairs look like fields from outside and can be overridden. They can be `static` too (`Config.instance`).
* A subclass replaces a method with `override`. Calls are dispatched on the real class of the object.
* `dynamic` allows adding properties (below). A class without a constructor gets an empty one. Visibility modifiers and `final` are parsed but not enforced yet.
* `trace(x)` and `"" + x` use the object's `toString()`; without one they print `[object ClassName]`.

### Interfaces

```as
public interface Shape {
  function area():Number;
  function get label():String;
}

public class Square implements Shape {
  private var side:Number;
  public function Square(side:Number) { this.side = side; }
  public function area():Number { return side * side; }
  public function get label():String { return "square"; }
}
```

An interface lists methods and accessors; a class can implement several, and an interface can `extend` others.
A value typed as the interface calls through it.

### is, as and casts

```as
var a:Animal = new Bird("owl");
trace(a is Bird, a is Animal, a is String);   // true true false
var b:Bird = a as Bird;                       // null when it is not a Bird
var c:Bird = Bird(a);                         // converts, same object
trace(b === c);
```

`as` gives `null` on a mismatch; `Type(value)` is a conversion that does not check. `is` also works with interfaces, `String`, `Number`,
`Boolean`, `int`, `uint` and `Function`.

### Static members and singletons

```as
public class Config {
  private static var _instance:Config;
  public var volume:int = 7;
  public static function get instance():Config {
    if (_instance == null) { _instance = new Config(); }
    return _instance;
  }
}
trace(Config.instance.volume);   // 7
```

`static var` initializers run before `Main` starts, in declaration order.

### Dynamic classes and Object

A `dynamic` class accepts properties it does not declare; `Object` is the plain version of the same idea.

```as
public dynamic class Bag { public var fixed:int = 1; }

var bag:Bag = new Bag();
bag.extra = "hello";
trace(bag.extra, bag.fixed);              // hello 1

var o:Object = {name: "cherry", tags: ["a", "b"]};
o.version = 2;
o["key with spaces"] = true;
trace(o.name, o.hasOwnProperty("version"), "tags" in o);   // cherry true true
delete o.version;
for (var k:String in o) trace(k);         // name tags key with spaces
```

## Collections

### Array

An `Array` holds values of any type, grows on demand and reads `null` past its end.

```as
var a:Array = [3, 1, 2];
a.push(4, 5);
a.sort();
trace(a, a.length);                       // 1,2,3,4,5 5
a.sort(function(x:*, y:*):Number { return y - x; });
trace(a.slice(0, 2), a.indexOf(3));       // 5,4 2
a.splice(1, 2, "x");
trace(a);                                 // 5,x,2,1
trace([1, 2, 3].map(function(v:*, i:int, arr:Array):* { return v * v; }));      // 1,4,9
trace([1, 2, 3, 4].filter(function(v:*, i:int, arr:Array):Boolean { return v % 2 == 0; }));   // 2,4
trace(new Array(3).length, a.join("-"));
```

Other methods: `pop shift unshift concat reverse lastIndexOf some every forEach sortOn`; `a.length = 0` clears.

### Vector

`Vector.<T>` is a list of one type. It checks indices (a bad one throws `RangeError`) and can be fixed in size; setting `length` cuts it or adds zeros (nulls for objects).

```as
var v:Vector.<int> = new <int>[3, 1, 2];
v.push(9);
v.sort(function(a:int, b:int):Number { return a - b; });
trace(v, v.length);                       // 1,2,3,9 4
var names:Vector.<String> = new Vector.<String>();
names.push("a", "b");
var fixed:Vector.<Number> = new Vector.<Number>(3, true);   // length 3, fixed
```

### Dictionary and List

```as
import cherry.collections.Dictionary;
import cherry.collections.List;

var d:Dictionary = new Dictionary();
d.set("one", 1);
d["two"] = 2;                             // same thing
trace(d.get("one"), d.has("three"), d.count);   // 1 false 2
d.remove("one");

var list:List.<int> = new List.<int>();
list.add(5);
list.add(6);
trace(list.size(), list.get(1));          // 2 6
```

A `Dictionary` takes any value as key, compared by value (numbers and strings by content). `List.<T>` is a typed growable list.

## Strings and regular expressions

```as
var s:String = "Hello, World";
trace(s.length, s.toUpperCase(), s.charAt(1), s.indexOf("World"), s.slice(-5));   // 12 HELLO, WORLD e 7 World
trace(s.split(", ").join("|"), s.replace("World", "Cherry"), s.substr(0, 5));
trace("  padded ".length, String.fromCharCode(72, 105), "abc".charCodeAt(1));      // 9 Hi 98
```

Strings are byte sequences in UTF-8: `"é".length` is 2.

Regular expressions have their own literal and the usual methods:

```as
var re:RegExp = /(\d+)-(\d+)/;
var m:Array = re.exec("call 555-1234 now");
trace(m[0], m[1], m[2], m.index);         // 555-1234 555 1234 5
trace("a1b22".replace(/\d+/g, "#"));      // a#b#
trace("2024-10-04".split(/-/), "x".match(/y/));
trace("john smith".replace(/(\w+) (\w+)/, "$2, $1"));    // smith, john
trace(/^[a-z]+@[a-z]+\.com$/i.test("Me@site.com"));      // true
```

Supported: alternation, groups, `(?:)`, lookahead `(?=)` `(?!)`, classes, `\d \w \s \b`, back-references, greedy and lazy
quantifiers, and the flags `g i m s x`. Replacement strings understand `$1`, `$&`, and a function can compute the replacement.

## Errors

```as
function risky(n:int):int {
  if (n < 0) throw new RangeError("negative: " + n);
  return n;
}

try {
  risky(-1);
} catch (e:RangeError) {
  trace(e.name + ": " + e.message);      // RangeError: negative: -1
} catch (e:Error) {
  trace("other error");
} finally {
  trace("done");
}
```

Any value can be thrown. The classes are `Error`, `ArgumentError`, `RangeError`, `TypeError`, `EvalError`, `ReferenceError`, `SecurityError`,
`SyntaxError`, `URIError` and `VerifyError`. Using a member of `null` throws `TypeError`; reading a `Vector` out of range throws `RangeError`.
An exception nobody catches prints `Uncaught Type: message` and ends the program with a failure status.

## Numbers, dates and JSON

```as
trace(Math.floor(2.7), Math.round(2.5), Math.max(1, 5, 3), Math.abs(-4), Math.pow(2, 10));   // 2 3 5 4 1024
trace(Math.sqrt(16), Math.PI.toFixed(2), (255).toString(16), (0.1 + 0.2).toFixed(1));        // 4 3.14 ff 0.3
trace(Number.MAX_VALUE > 1e308, int.MAX_VALUE, uint.MAX_VALUE);

var d:Date = new Date(2024, 0, 31, 10, 20);      // month is 0-11
d.month = 1;                                      // overflows into March
trace(d.getFullYear(), d.getMonth(), d.getDate());   // 2024 2 2
trace(new Date(0).toISOString());                 // 1970-01-01T00:00:00.000Z

var text:String = JSON.stringify({id: 7, tags: ["a", "b"]});
trace(text);                                      // {"id":7,"tags":["a","b"]}
var back:Object = JSON.parse(text);
trace(back.id, back.tags.length);                 // 7 2
```

## Untyped values

A value typed `*` can still be used with the dot and bracket syntax; the lookup happens when the program runs. It works on `Object`, `Array`,
`Dictionary`, `String` and on the public fields (and methods) of your own classes.

```as
function describe(x:*):String {
  if (x is Array) return "array of " + x.length;
  if (x is String) return "string of " + x.length;
  if (x is Number) return "number";
  return typeof x;
}
trace(describe([1, 2]), describe("abc"), describe(4), describe(null));   // array of 2 string of 3 number object

var p:* = new Vec2(1, 2);
p.x = 10;
trace(p["x"], p.y);                                // 10 2
```

An untyped value can be `undefined` as well as `null`: they are equal with `==` and different with `===`, and what was never assigned
(a `*` variable, a property that does not exist, an array element past the end) is `undefined`. Operators work on what the value holds:
`+` adds numbers and joins text, so `x + 1` is `"a1"` when `x` is `"a"`. A method that the value does not have, a property that is not visible, or
a call with too few arguments throws the error AS3 throws; see [ActionScript 3](as3.md) for the list.

## Memory

Objects are reference counted: one is freed as soon as nothing refers to it, so there are no collection pauses. Cycles (a parent and a
child that point at each other) are never freed: clear one side (`child.parent = null`) or keep that link in a `WeakRef`. The memory grows
when the program needs more and is not returned. Typed code (`Number`, `int`, your classes, `Vector.<T>`) is much faster than untyped
code: a `*` value is boxed, and a property of an untyped object is looked up by name each time.

## Where next

* [ActionScript 3](as3.md): what differs from AS3.
* [API reference](api/): every class and function.
