---
title: Naming
nav_order: 4
---

# Naming
{: .no_toc }

A name says what kind of thing it is. This is how names are chosen in the library, in what the compiler knows by name, and in the bindings to the host. The C of the runtime and of the compiler follows its own style guide (`bin/docs-old/style.md` in the repository).

1. TOC
{:toc}

## The library

* Classes in `PascalCase`, methods and variables in `camelCase`, constants in `UPPER_SNAKE`, packages in lower case. No `_` in an identifier except in a constant.
* A value that is only read is a **getter**, as in AS3 (`Rect.right`, `Window.width`, `Vec2.length`, `FS.cwd`, `List.count`). An action, or a computation that takes arguments, is a **method** (`Vec2.distance(o)`, `Window.toggleFullscreen()`). A read that costs something or changes something stays a method too (`Rng.next()`, `Font.standard()`).
* A boolean that is only read is `isX` or `hasX` (`Window.isFullscreen`, `GUI.isDocking`, `DockNode.isLeaf`). A boolean that can be set keeps the adjective (`vsync`, `visible`, `fixed`). Names AS3 already has stay as they are (`File.exists`, `visible`). A query that takes arguments is a method named for the question (`FS.exists(path)`, `Rect.contains(x, y)`, `Dictionary.has(key)`).
* What can be read back is a **get/set pair**, not `setX`: `Window.title`, `Window.vsync`, `Window.targetFps`, `Mouse.cursor`, `Batcher.frameBuffer`, `Window.clipboard`. `setX(...)` is for what takes more than a value or cannot be read back (`Window.setFrameEvent(fn)`, `GUI.setFocus(id)`). One exception: `Batcher.setColor(c)` and `getColor()`, because `color(r, g, b, a)` already has the name, and AS3 has no overloading.
* An integer count is `xCount` (`vertexCount`), or `count` when it counts the thing itself (`List.count`, `Dictionary.count`); a collection is a plural noun (`droppedFiles`, `uniformNames`).
* AS3 has no overloading, so a variant of an operation has a suffix: `Ex` (more parameters or a transform: `imageEx`, `textureEx`), `Lines` (the outline: `rectLines`), `Dashed` (`rectDashed`). The ones of `Batcher` that pick a part of a texture are named for the part (`texture`, `textureRegion`, `textureRect`), and the gradients start with `gradient` (`gradientRect`).
* One class to a file, named as the class. The files in `source/library/` itself hold the global functions and the built-ins, by subject (`Heap.as`, `Dynamic.as`). What they define is visible in every program, so a program that defines the same name is ignored without a warning: keep their names unlikely, and put what can go in a class in a class.

## What the compiler knows: `__` and camelCase

A name that the compiler looks up, or emits a call to, starts with `__`. Nothing else does. The `_` appears only in `__set_<field>`, because the compiler builds that name from the name of a field.

| Kind | Names |
|---|---|
| Class protocol, called for the syntax of the language | `__get`, `__set`, `__getNum`, `__setNum`, `__push`, `__set_<field>` (a write to a field goes through it: `Array.length`) |
| Instructions the compiler writes in place (declared `native` in `Intrinsics.as`) | `__memLoadF64`, `__memStoreI32`, `__memCopy`, `__memFill`, `__memPages`, `__memGrow` and the other `__memLoad*`/`__memStore*`, `__strAddr`, `__addrStr`, `__objAddr`, `__addrObj`, `__anyAddr`, `__addrAny`, `__destroy`, `__min`, `__max` |
| Handled by the compiler without a definition | `__cellLoad`, `__cellStore`, `__retainT`, `__releaseT`, `__replaceT`, `__reflectGet`, `__reflectSet`, `__reflectNames`, `__reflectAll`, `__reflectFlags`, `__className`, `__isDynamic` |
| The memory manager, called by the code it generates | `__gcAlloc`, `__gcRetain`, `__gcRelease`, `__gcFree`, `__boxF64`, `__boxRef`, `__unboxF64`, `__unboxRef`, `__boxTag`, `__valueTruthy`, `__valueEqual`, `__valueHash`, `__strOfBox`, `__numStr`, `__heapFree`, `__anyToNumber`, `__looseEquals`, `__strictEquals`, `__weakClear`, and the natives that reach them from the library: `__retain`, `__release`, `__free`, `__tag`, `__equal`, `__hash` |
| Dynamic values, strings, errors | `__str`, `__strConcat`, `__strEqual`, `__strCompare`, `__dyn` (the field of `Object`) and `__dyn*` with its `__dyn*Out` variants, `__keys`, `__values`, `__toObject`, `__toNumber`, `__apply`, `__rest`, `__nullRef`, `__notCallable`, `__argCountError`, `__reportUncaught` |

A helper that only the library uses has an ordinary name and is `private` or `internal` (`RegExp.matchStart`, `Array.hasNegative`, `Object.hasOwn`). `memAlloc` and `memFree` are the allocation functions of the library: not the compiler's, so plain camel case.

## Bindings: the names of what the host gives

A `native` function that is not one of the above is imported from the host, under the name it is declared with: `<module>_<camelCase>`, the module being the area it belongs to: the lower case name of the class that declares it (`window`, `mouse`, `keyboard`) or, for the ones declared in the files of the library root, the area (`fs`, `trace`, `number`, `date`).

* `window_open`, `window_setTitle`, `window_getClipboard`, `mouse_isDown`, `mouse_wheelX`, `keyboard_nextChar`, `fs_open`, `fs_listRead`, `fs_handleRead`, `trace_print`, `trace_error`, `number_format`, `date_now`.
* The natives of `OpenGL` are declared bare (`clear`, `genBuffer`) and imported as `gl_<name>` (`gl_clear`, `gl_genBuffer`): the compiler adds the prefix. It is the one class with no wrapper over its natives.
* A native that is an AS3 global keeps the name AS3 gives it: `parseFloat`, `parseInt`, `getTimer`, and the functions of `Math`.

In the C of the runtime a native has the same name as its import (`window_open`, `fs_listRead`); the ones for AS3 globals are `host_<snake_name>` (`host_parse_float`, `host_math_sin`) so they cannot clash with the C library, and the ones of `OpenGL` are `gl_<Name>` (`gl_Enable`), as the function of the driver they call is `gl.Enable`. The functions of a file that are not natives are `static` and named by what they do (`call_callback`, `handle_event`, `load_gl`).
