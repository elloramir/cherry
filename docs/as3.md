---
title: ActionScript 3
nav_order: 3
---

# Differences from AS3
{: .no_toc }

Cherry runs the language and the built-in classes of AS3, not the Flash packages (`flash.*`). It is checked against the
[avmplus](https://github.com/adobe-flash/avmplus) acceptance tests, adapted in `tests/as3`. Only the differences are listed here.

1. TOC
{:toc}

## Compile errors that AS3 reports late or never

Compilation is always strict. These are errors at compile time:

* wrong number of arguments, a call to something that does not exist, an undefined name;
* an assignment to a constant, a method or a getter-only property;
* a static member used through an instance or a subclass (statics are not inherited);
* a use of an `internal` class, variable or function of another package, or of a `private` or `protected` member from outside.

On an untyped (`*`) value the same mistakes throw when they run: `ReferenceError` #1069, #1056, #1074, #1077, `ArgumentError` #1063,
`URIError` #1052. No other Flash error number is reproduced.

## Behavior

* `undefined` is a value of its own: `null === undefined` is false, `typeof undefined` is `"undefined"`. A typed variable cannot hold it:
  it becomes `null`, `NaN` (`Number`) or `0` (`int`).
* A `Number` never assigned is 0, not `NaN`.
* Strings are UTF-8: `length`, `charAt` and `charCodeAt` count bytes.
* The package with no name is shared by all files and visible everywhere. An `import` is valid in the whole file.
* An instance `const` can be assigned once in the constructor, even with an initial value.
* `include "file"` pastes the file where it is written, found next to the including file.
* There is no classpath setting or project file: a program is one file, or a folder with a `Main.as` that is the root of its packages (`-I` adds roots). Only the files the program names are compiled.
* A stack overflow is a trap, not a catchable `Error`.

## Not supported

* Classes as values: no storing, passing or iterating a class; no `new cls()`, `x is types[i]`, `Class(x)` on a variable.
* Functions as constructors and `prototype`. A function inside a method uses the `this` of the method.
* Namespaces as values: `use namespace`, `ns::name`, `namespace ns = "uri"` work at compile time; a namespace cannot be stored, returned
  or used as `x.ns::[expr]`.
* An event loop. `setTimeout`, `setInterval`, `clearTimeout`, `clearInterval` and anything else that runs code later do not exist. A program
  runs `Main`, and with a window the frame callback, then ends; use `getTimer()` in the frame to measure time.
* `eval`, `with`, E4X, `Proxy`, a class inside a function, `float` and `float4`.
