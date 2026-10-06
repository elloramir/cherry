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

Graphics objects need an open window, so they are created in `onInit` and handed to each other: a `GPU` takes the `Window`, and a `Renderer2D`,
a `Texture` or a `Shader` takes the `GPU`. Creating a `GPU` before the window is open throws an `Error`.

Drawing is immediate mode: everything is queued and shown when `onFrame` returns. The render state (blend mode, depth test, shader, color and
matrices) starts every frame at its defaults.

```as
override public function onInit():void {
  gfx = new Renderer2D(new GPU(this));
}

override public function onFrame():void {
  gfx.begin();
  gfx.clear(new Color(0, 0, 0));
  gfx.setColor(new Color(1, 1, 0));
  gfx.circle(100, 100, 40);
}
```

`Renderer2D` draws in pixel coordinates with the origin at the top-left (`begin()` sets that projection). It has filled shapes (`rect`,
`roundRect`, `circle`, `ellipse`, `pie`, `triangle`, `polygon`, `gradientRect`), outlines of all of them with a `lineWidth`, lines and polylines,
textures (`texture`, `textureRegion`, `textureRect`, `textureEx`, `nineSlice`), a transform stack, `scissor`, blend modes, shaders and text. The color,
line width, blend mode, shader and transform stay as set until changed. For 3D, or for anything else, use the `GPU` directly: set a perspective projection and a model-view matrix, then send vertices.

```as
gpu.setDepthTest(true);
gpu.matrixMode(GPU.PROJECTION);
gpu.loadIdentity();
gpu.perspective(1.0, width() / height(), 0.1, 100);
gpu.matrixMode(GPU.MODELVIEW);
gpu.loadIdentity();
gpu.translatef(0, 0, -3);
gpu.rotatef(angle, 0, 1, 0);
gpu.begin(GPU.QUADS);
```

`Texture` uploads RGBA pixels (nearest sampling unless `smooth`), `GPU.setBlend` selects the blend mode (`BLEND_ALPHA` is the default) and `Shader`
compiles a fragment function, `vec4 effect(vec4 color, sampler2D tex, vec2 uv)`, that `GPU.setShader` applies to what is drawn next.
A shader has no uniforms yet: the renderer underneath only feeds it the vertex color, the texture and the texture coordinate.

Text is drawn with a `Font`, a bitmap atlas with the glyphs cut from it. `Font.standard()` (DejaVu Sans, anti-aliased, ASCII and Latin-1) comes with
Cherry and `Font.load("x.fnt")` reads the text format of BMFont with its PNG page. Strings are UTF-8, and the font reads them that way, so
accented letters work. `gfx.print(font, "score 10", x, y, scale)` draws a line (or several, separated by "\n"). For wrapping, alignment, a
shadow or an outline use a `Text`, which lays itself out and measures itself (`width`, `height`) and is drawn with `gfx.text(t, x, y)`.
`Image.load("x.png")` decodes a PNG into RGBA bytes that `new Texture(gpu, image.data.pointer, image.width, image.height)` uploads.

A `RenderTarget` is a blank texture to draw into. Select it with `GPU.setTarget`, draw (a `Renderer2D` sized by `begin()` uses the target's size),
select `null` to go back to the window and draw the target like any other texture. Each target has its own matrices and render state, which start at
their defaults every time it is selected, and what the window shows is what the target held when it was last deselected.

```as
gpu.setTarget(buffer);
gfx.begin();
gfx.clear(new Color(0, 0, 0, 0));
gfx.circle(32, 32, 20);
gpu.setTarget(null);
gfx.begin();
gfx.texture(buffer, 100, 100, 2);
```

## GUI

`cherry.gui.GUI` is an immediate-mode user interface: every frame the program describes the windows and controls it wants and gets the results back, and
the GUI keeps only what must survive between frames (window places and stacking, scrolling, the focus). It draws nothing itself: a frame produces a list of
`Command` (clip, rectangle, text, icon) that `Renderer2D.gui` carries out. See `examples/gui.as`.

```as
gui.poll(window);                  // the mouse and the keyboard of a window
gui.begin();
if (gui.beginWindow("Settings", 20, 20, 240, 180)) {
  gui.row([120, -1]);              // cells: 120 pixels, then what is left
  gui.label("volume");
  volume = gui.slider("volume", volume, 0, 100, 1, 0);
  if (gui.button("Quit")) { quit(); }
  gui.endWindow();
}
gui.end();
gfx.gui(gui);
```

Controls: `label`, `text` (a wrapped paragraph), `button`, `checkbox`, `slider`, `number`, `textbox`, `header`, `beginTree`, `beginPanel` (a scrolling region), windows
and popups. A control returns its new value; `gui.changed` and `gui.submitted` say whether the last one changed or was confirmed. Windows can be dragged,
resized and closed, and come to the front when clicked. Layout is by rows (`row`, `width`, `height`, `beginColumn`); `GUI.style` holds the font, the
sizes and the colors. Two controls with the same label share an id, so scope them with `pushId`. Windows can be docked: `gui.enableDocking(window)` makes an invisible window the size of the program's window (less `gui.dockMargin`), the dockspace, and nothing else has to be
called. A window dragged by its title can be dropped on the guides that appear (as a tab, beside a window, or on an edge of the dockspace), a tab dragged out becomes a free window
again, and the splitters between docked windows can be dragged; what no window takes stays free, `gui.dockCenter()`, for the program to draw in. A program sets up the first layout with
`dockRoot()`, `dockSplit(node, side, ratio)` and `dockWindow(title, node)`; `NO_DOCK` keeps a window free. Without a window, call `gui.dockspace(x, y, w, h)` every frame.
Without `poll`, feed the input with `mouseMove`,
`mouseDown`, `mouseUp`, `scroll`, `keyDown`, `keyUp` and `typed`.

## Input

The keyboard and the mouse belong to a window: `keyboard.isDown(Keyboard.LEFT)`, `mouse.x`, `mouse.y` and `mouse.isDown(0)` report the state at the time of
the call, and `mouse.wheelX` and `mouse.wheelY` how far the wheel turned since the previous frame. Inside a `Window` they are its own properties; elsewhere
use `window.keyboard` and `window.mouse`. Key codes are the AS3 ones.

## Windows

A `Window` is a handle the runtime gives it when it is opened (`window.handle`), and everything that depends on a window is made from it: its `keyboard`
and `mouse`, the `GPU` (`new GPU(window)`), and through the GPU the renderers, textures, shaders and render targets. Nothing is global, so a runtime
that can open several windows needs no change in programs. The desktop runtime has one window: opening a second one throws an `Error`.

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
