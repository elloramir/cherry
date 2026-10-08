---
title: Get started
nav_order: 1
permalink: /
---

# Get started
{: .no_toc }

1. TOC
{:toc}

## Build

Cherry is a single C99 program (the compiler, the WebAssembly interpreter and the desktop runtime are linked into one binary).
On Linux you need `cc`, `xxd` and the X11/OpenGL development headers:

```console
$ sudo apt-get install build-essential xxd libx11-dev libxi-dev libxcursor-dev libegl1-mesa-dev libgles2-mesa-dev
$ ./build.sh
```

The result is `bin/cherry`.

The binary, and an executable made with `cherry build --target=desktop`, link `libX11`, `libXi`, `libXcursor`, `libEGL` and `libGLESv2` when they start, so a machine that runs them needs those libraries (`libegl1` and `libgles2` on Debian and Ubuntu), even for a program with no window.

## Commands

| Command | What it does |
|---|---|
| `cherry run game.as` | compile and run one file in the desktop runtime |
| `cherry run game/` | compile and run the program in a folder: `game/Main.as` and the files it imports (see [Several files](overview.md#several-files)) |
| `cherry build game.as -o game.wasm` | compile to a WebAssembly module (`--target=wasm`, the default) |
| `cherry build game.as --target=desktop -o game` | build a standalone executable (the module is glued to a copy of the runtime) |
| `cherry build game.as --target=web` | web page and loader (a stub for now) |
| `cherry game.wasm` | run a compiled module |
| `cherry check game.as` | parse and type-check only |
| `cherry ast game.as` | print the syntax tree (`--with-lib` includes the builtin library) |
| `cherry tokens game.as` | print the tokens |
| `cherry doc source/library -o docs/api` | generate Markdown API docs from the doc comments of `.as` files |

`run`, `build` and `check` also take a folder. `-I a:b` adds more folders to search for imports of a folder program. `--time` and `--stats` print the duration of each phase and the size of the module; `cherry --help` lists everything.

## A first program

The entry point is the constructor of the top-level class `Main`, which is required (the compiler stops with an error when it is missing):

```as
package {
  public class Main {
    public function Main() {
      trace("hello from Cherry");
    }
  }
}
```

`trace` prints its arguments separated by spaces. An exception that nobody catches prints `Uncaught Type: message` to the error output and
ends the program with a failure status.

## A window

`cherry.system.Window`, `Keyboard` and `Mouse` have nothing but static members: open the window in the constructor of `Main` and give it the methods to call (a method keeps its object, no `bind` is needed). The init event comes once the window exists, which is when the graphics can be used; the frame event comes for every frame. An exception that nobody catches in one of them prints `Uncaught Type: message`, closes the window and ends the program with a failure status, as it does in `Main`:

```as
package {
  import cherry.graphics.Color;
  import cherry.graphics.Batcher;
  import cherry.system.Keyboard;
  import cherry.system.Window;

  public class Main {
    private var x:Number = 0;
    private var gfx:Batcher;

    public function Main() {
      Window.open("demo", 960, 540);
      Window.setInitEvent(init);
      Window.setFrameEvent(frame);
    }

    private function init():void {
      gfx = new Batcher();
    }

    private function frame():void {
      if (Keyboard.isPressed(Keyboard.ESCAPE)) { Window.close(); }
      x += 120 * Window.deltaTime();
      gfx.beginFrame();
      gfx.setColor(new Color(1, 0.3, 0.4));
      gfx.rect(x % 900, 200, 60, 60);
      gfx.clear(new Color(0.1, 0.1, 0.12));
      gfx.endFrame();
    }
  }
}
```

What the window, the keyboard and the mouse can do, beyond the frame event:

| | |
|---|---|
| the window | `setTitle`, `isFullscreen` and `toggleFullscreen`, `isFocused`, `isMinimized`, `dpiScale`, `width()` and `height()`, `time` and `fps`, `setVsync` and `setTargetFps`, `clipboard`, `droppedFiles` |
| its events | `setInitEvent`, `setFrameEvent`, `setInputEvent`, `setResizeEvent`, `setFocusEvent`, `setCloseRequestEvent` (with `cancelClose`), `setDropEvent`, `setCloseEvent` |
| the keyboard | `isDown`, `isPressed`, `isReleased`, `isUp` for the key codes, and `nextChar` for what was typed (Unicode, as the layout makes it) |
| the mouse | `x`, `y`, `deltaX`, `deltaY`, `wheelX`, `wheelY`, the buttons as for keys, `show`, `hide`, `lock`, `unlock`, `setCursor` |

Frames wait for the display by default; `Window.setVsync(false)` shows each one as soon as it is drawn, and `Window.setTargetFps(144)` holds a program to a rate then.

The graphics are layers you can use from the bottom. `OpenGL` is OpenGL ES 3 as the program gets it: its constants and its functions, one for one (`OpenGL.clear(OpenGL.COLOR_BUFFER_BIT)`), and nothing else. `Texture`, `FrameBuffer` and `Shader` make and keep what takes many calls: an image in video memory, a place to draw that is not the window, and a program that knows its uniforms and attributes and takes values for the uniforms. `Batcher` does the 2D drawing on top of them, into the window or into a `FrameBuffer` (`setFrameBuffer`), with its own `Shader` or one you give it (`pushShader`). The `examples/cube.as` draws in 3D with `OpenGL` and `Shader` alone.

`Window.deltaTime()` is the duration of the last frame in seconds: scale movement by it so the speed does not depend on the refresh rate.

The `examples/` folder has complete programs: a 3D cube, an Asteroids clone, a GUI demo and `tinylink`, a platformer with sprites, tilesets, rooms and a boss.
