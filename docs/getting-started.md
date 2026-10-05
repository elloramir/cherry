---
title: Getting started
nav_order: 2
---

# Getting started
{: .no_toc }

1. TOC
{:toc}

## Build

Cherry is a single C99 program (the compiler, the WebAssembly interpreter and the desktop runtime are linked into one binary).
On Linux you need `cc`, `xxd` and the X11/OpenGL development headers:

```console
$ sudo apt-get install build-essential xxd libx11-dev libxi-dev libxcursor-dev libgl1-mesa-dev
$ ./build.sh
$ ./test.sh        # compile and run every test
```

The result is `bin/cherry`.

## Commands

| Command | What it does |
|---|---|
| `cherry run game.as` | compile and run |
| `cherry game.as -o game.wasm` | compile to a WebAssembly module |
| `cherry game.wasm` | run a compiled module |
| `cherry build game.as -o game` | build a standalone executable (the module is glued to a copy of the runtime) |
| `cherry doc src/lib -o docs/api` | generate Markdown API docs from the doc comments of `.as` files |

## A first program

The entry point is the constructor of the class named `Main`, or a `static function main()`:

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

Extend `cherry.system.Window`, open it in the constructor and draw in `onFrame`:

```as
package {
  import cherry.gpu.GPU;
  import cherry.graphics.Draw;
  import cherry.graphics.Color;
  import cherry.system.Window;

  public class Main extends Window {
    private var x:Number = 0;

    public function Main() {
      open("demo", 960, 540);
    }

    override public function onFrame():void {
      x += 2;
      GPU.clearColor(0.1, 0.1, 0.12, 1);
      GPU.clear();
      new Color(1, 0.3, 0.4).apply();
      Draw.rect(x % 900, 200, 60, 60);
      GPU.draw();
    }
  }
}
```

See [Runtime](runtime.md) for the details and the `examples/` folder for complete games.
