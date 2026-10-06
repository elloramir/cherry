---
title: ActionScript 3
nav_order: 5
---

# ActionScript 3
{: .no_toc }

Cherry runs ActionScript 3 programs: the language and its built-in classes, not the Flash packages (`flash.display`, `flash.events`, ...).
The compatibility is measured against the acceptance tests of [avmplus](https://github.com/adobe-flash/avmplus), the AS3 virtual machine,
which are adapted to Cherry in `tests/as3`. This page lists where Cherry behaves differently and why.

1. TOC
{:toc}

## Checked when compiling

AS3 reports some mistakes only when the program runs, or not at all when the code is not compiled in strict mode. Cherry always compiles
strictly, so these are compile errors:

* a method called with too few or too many arguments, a call to something that does not exist, a name that is not defined;
* an assignment to a constant, to a method or to a property that has only a getter;
* a static member used through an instance, or through a subclass (statics are not inherited);
* a class, variable or function that is `internal` to another package, and the use of a `private` or `protected` member from outside.

The same mistakes made on an untyped (`*`) value are found when the program runs and throw the usual errors:
`ReferenceError` #1069 (a property that is not there, or not visible), #1056 (a property that cannot be created on a sealed class),
#1074 (a write to a property with only a getter) and #1077 (a read of one with only a setter), `ArgumentError` #1063 (too few arguments) and
`URIError` #1052. The other error numbers of the Flash runtime are not reproduced.

## Untyped values

A declaration without a type is `*`. A `*` holds anything, and `undefined` is a value of its own: `null === undefined` is false, `null == undefined`
is true, `typeof undefined` is `"undefined"`, and what was never assigned (a variable, a field, a property that does not exist, an array element
past the end) is undefined. A typed variable cannot hold it: it becomes `null` (a `String` or a class), `NaN` (a `Number`) or `0` (an `int`).

## Not supported

* **Classes are not values.** A class name can be written where a type or a `new` is expected, and its static members are used through it,
  but it cannot be stored in a variable, passed around, put in an array, iterated with `for in` or deleted. `x is types[i]`, `new cls()`
  and `Class(...)` on a variable do not exist.
* **Functions are not constructors.** `new Point(1, 2)` needs a class; `prototype`, and a free function that fills in `this`, are not part of the
  language. A function written inside a method uses the `this` of the method, wherever it is stored.
* **Namespaces are compile-time names.** `use namespace`, `ns::name`, `namespace ns = "uri"` and `ns function f()` work, and a name
  on an untyped value is looked up in the namespaces that are open at that place. A namespace is not a value: it cannot be stored, returned or
  written as `x.ns::[expr]`, and two names for the same URI are two namespaces.
* **`eval`, `with`, E4X and the `Proxy` class.**
* **A class written inside a function.**
* **A stack overflow is a trap**, not an `Error` that can be caught.
* **`float` and `float4`.**

## Different on purpose

* The package with no name is shared by every file and everything in it is visible everywhere, like the script scope of AS3.
  An `import` is valid in the whole file, also when it is written inside a class.
* Strings are UTF-8: `length`, `charAt` and `charCodeAt` count bytes.
* An instance `const` can be assigned once by the constructor of its class, also when it has an initial value.
* A `Number` that was never assigned is 0, not `NaN`.
* `include "file"` pastes the statements of the file where it is written, and looks for it next to the file that includes it.
