---
title: Runtime
nav_order: 4
---

# Runtime
{: .no_toc }

1. TOC
{:toc}

## How a program runs

`cherry run` compiles the program to WebAssembly and runs it in the desktop runtime (a wasm3 interpreter with a sokol window/GPU layer).
The module exports `main`, which runs the `static var` initializers and then creates the `Main` instance; its constructor is the entry point.

* With no window the program ends when the entry point returns.
* A class that extends `Window` and calls `open()` keeps the program alive: the runtime calls `onInit` once, `onFrame` every frame,
  `onEvent` for input events and `onClose` at the end.

## Drawing

Drawing is immediate mode. Everything is queued by `Draw` (shapes, textures) or `GPU` (vertices, matrices) and shown by `GPU.draw()` at the end of the frame.

```as
GPU.clearColor(0, 0, 0, 1);
GPU.clear();
new Color(1, 1, 0).apply();
Draw.circle(100, 100, 40);
GPU.draw();
```

For 3D set a perspective projection and a model-view matrix, then draw with `GPU.begin(GPU.QUADS)` or `Draw.cube()`:

```as
GPU.matrixMode(GPU.PROJECTION);
GPU.loadIdentity();
GPU.perspective(1.0, width() / height(), 0.1, 100);
GPU.matrixMode(GPU.MODELVIEW);
GPU.loadIdentity();
GPU.translatef(0, 0, -3);
GPU.rotatef(angle, 0, 1, 0);
Draw.cube();
```

## Input

`Keyboard.isKeyDown(Keyboard.LEFT)` and `Mouse.x()`, `Mouse.y()`, `Mouse.isButtonDown(0)` report the state at the time of the call.
Key codes are the AS3 ones.

## Memory

Memory management is part of the standard library, not of the host: the allocator, the reference counts and the boxes that carry `*` values are written in
ActionScript (`Heap.as`) and compiled into every program, and the compiler writes the hot paths (retain, release, small allocations) in place.

Everything the program allocates is reference counted: objects, strings, boxes, closures and the cells that hold captured variables.
Assigning a reference retains it and overwriting or leaving a variable releases it; when the count reaches zero the object runs its `dispose()` method
(if it has one), releases its reference fields and is freed. A value that is created and never stored (a call result, a concatenation, a literal passed
as an argument) is released when its statement ends.

Reference cycles are not collected: a parent that holds its child while the child holds its parent keeps both alive. Break them with a `WeakRef`,
a reference that does not keep its target alive:

```as
public class Child {
  private var parent:WeakRef;
  public function Child(parent:Parent) { this.parent = new WeakRef(parent); }
  public function owner():Parent { return Parent(parent.target); }   // null once the parent is gone
}
```

## What the host provides

A runtime only has to supply the platform natives: printing (`trace`), time (`getTimer`, `Date`), the transcendental functions of `Math`,
`parseFloat`, `parseInt` and number formatting, plus the window, GPU and input layers. Everything else, including `String`, `Array` and the
memory manager, is compiled from the library, so a new runtime (the web one is a stub today) does not have to reimplement it.

Targets are chosen with `cherry build --target=wasm|desktop|web`.

## Standalone executables

`cherry build game.as --target=desktop -o game` copies the runtime and appends the compiled module to it. The result has no dependencies besides the system libraries.
