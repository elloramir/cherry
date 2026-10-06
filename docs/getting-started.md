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
$ sudo apt-get install build-essential xxd libx11-dev libxi-dev libxcursor-dev libgl1-mesa-dev
$ ./build.sh
```

The result is `bin/cherry`.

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

Extend `cherry.system.Window`, open it in the constructor, create the graphics objects in `onInit` and draw in `onFrame`; `Main` only has to create it:

```as
package {
  import cherry.graphics.Color;
  import cherry.graphics.Renderer2D;
  import cherry.graphics.gpu.GPU;
  import cherry.system.Window;

  public class Demo extends Window {
    private var x:Number = 0;
    private var gfx:Renderer2D;

    public function Demo() {
      open("demo", 960, 540);
    }

    override public function onInit():void {
      gfx = new Renderer2D(new GPU(this));
    }

    override public function onFrame():void {
      x += 120 * deltaTime();
      gfx.begin();
      gfx.clear(new Color(0.1, 0.1, 0.12));
      gfx.setColor(new Color(1, 0.3, 0.4));
      gfx.rect(x % 900, 200, 60, 60);
    }
  }

  public class Main {
    public function Main() {
      new Demo();
    }
  }
}
```

`deltaTime()` is the duration of the last frame in seconds: scale movement by it so the speed does not depend on the refresh rate.

The `examples/` folder has complete games.
