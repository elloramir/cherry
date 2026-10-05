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
The module exports `main`, which creates the `Main` instance (or calls `Main.main()`) after running the `static var` initializers.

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

Objects are reference counted by the host. Strings produced by concatenation are not tracked yet (they are not freed), and reference cycles are
never collected, so break cycles by hand (set the field to `null`) in long running programs.
Closures keep the variables they capture in heap cells that are not freed either.

## Standalone executables

`cherry build game.as --target=desktop -o game` copies the runtime and appends the compiled module to it. The result has no dependencies besides the system libraries.
