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

The result is `bin/cherry` (`bin/cherry.exe` on Windows, built in MSYS2 MinGW64). It builds on Linux, macOS (a universal binary, x86_64 and arm64) and Windows.

On Linux the binary, and an executable made with `cherry build --target=desktop`, link `libX11`, `libXi`, `libXcursor`, `libEGL`, `libGLESv2` and `libasound` when they start, so a machine that runs them needs those libraries (`libegl1`, `libgles2` and `libasound2` on Debian and Ubuntu), even for a program with no window. On Windows and macOS nothing needs to be installed; the graphics run on desktop OpenGL (3.3 on Windows, 4.1 on macOS), and shaders written in GLSL ES 3.00 are translated by the runtime.

### Executables for other systems

`cherry build game/ --target=desktop --platform=windows|macos|linux` makes the executable of another system from the cherry binary of that system, looked for in `bin/runtime/` (`cherry-windows.exe`, `cherry-macos`, `cherry-linux`) or given with `--runtime <file>`. `./build.sh windows` cross-compiles `bin/runtime/cherry-windows.exe` with MinGW-w64; every [release](https://github.com/elloramir/cherry/releases) ships the binaries of all three systems (`cherry-linux`, `cherry-macos`, `cherry-windows.exe`).

- Windows: `game.exe`, a window program (no console); errors are shown in a dialog.
- macOS: `Game.app`, an application bundle; the module is `Contents/Resources/main.wasm` and the program runs in `Contents/Resources`, where its data files go.
- The program reads its files relative to where it runs, so they go next to the executable (Linux, Windows) or in `Contents/Resources` (macOS).

## Commands

| Command | What it does |
|---|---|
| `cherry run game.as` | compile and run one file in the desktop runtime |
| `cherry run game/` | compile and run the program in a folder: `game/Main.as` and the files it imports (see [Several files](overview.md#several-files)) |
| `cherry build game.as -o game.wasm` | compile to a WebAssembly module (`--target=wasm`, the default) |
| `cherry build game.as --target=desktop -o game` | build a standalone executable (the module is glued to a copy of the runtime) |
| `cherry build game.as --target=desktop --platform=windows` | the executable for another system: `windows` (`game.exe`), `macos` (`Game.app`) or `linux` |
| `cherry build game.as --target=web -o dir` | a folder with a web page that runs the program in the browser (see [On the web](#on-the-web)) |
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
      x += 120 * Window.deltaTime;
      gfx.beginFrame();
      gfx.clear(new Color(0.1, 0.1, 0.12));
      gfx.setColor(new Color(1, 0.3, 0.4));
      gfx.rect(x % 900, 200, 60, 60);
      gfx.endFrame();
    }
  }
}
```

What the window, the keyboard and the mouse can do, beyond the frame event:

| | |
|---|---|
| the window | `title`, `isFullscreen` and `toggleFullscreen`, `isFocused`, `isMinimized`, `dpiScale`, `width` and `height`, `deltaTime`, `time` and `fps`, `vsync` and `targetFps`, `clipboard`, `droppedFiles` |
| its events | `setInitEvent`, `setFrameEvent`, `setInputEvent`, `setResizeEvent`, `setFocusEvent`, `setCloseRequestEvent` (with `cancelClose`), `setDropEvent`, `setCloseEvent` |
| the keyboard | `isDown`, `isPressed`, `isReleased`, `isUp` for the key codes, and `nextChar` for what was typed (Unicode, as the layout makes it) |
| the mouse | `x`, `y`, `deltaX`, `deltaY`, `wheelX`, `wheelY`, the buttons as for keys, `show`, `hide`, `lock`, `unlock`, `cursor` |

Frames wait for the display by default; `Window.vsync = false` shows each one as soon as it is drawn, and `Window.targetFps = 144` holds a program to a rate then.

The graphics are layers you can use from the bottom. `OpenGL` is OpenGL ES 3 as the program gets it: its constants and its functions, one for one (`OpenGL.clear(OpenGL.COLOR_BUFFER_BIT)`), and nothing else. `Texture`, `FrameBuffer` and `Shader` make and keep what takes many calls: an image in video memory, a place to draw that is not the window, and a program that knows its uniforms and attributes and takes values for the uniforms. `Batcher` does the 2D drawing on top of them, into the window or into a `FrameBuffer` (`frameBuffer`), with its own `Shader` or one you give it (`pushShader`). The `examples/cube.as` draws in 3D with `OpenGL` and `Shader` alone.

`Window.deltaTime` is the duration of the last frame in seconds: scale movement by it so the speed does not depend on the refresh rate.

## Sound

`cherry.audio` plays sounds through one stereo mixer, with or without a window. A `Sound` is samples handed to the mixer, read from a WAV file (`Sound.load`) or made from a `Wave`, samples in memory that a program can fill itself. `play` returns the `Voice` that plays it, which takes a volume, a pan, a pitch and a pause as it plays; up to `Audio.VOICES` play at once, and `Audio` has the volume and the pause of everything:

```as
private var shot:Sound;
private var hum:Sound;
private var engine:Voice;

private function init():void {
  shot = Sound.load("assets/shot.wav");
  hum = Sound.load("assets/engine.wav");
  engine = hum.play(0.4, 0, 1, true);
}

private function frame():void {
  if (Mouse.isPressed(0)) { shot.play(0.8, Math.random() - 0.5, 0.9 + Math.random() * 0.2); }
  engine.pitch = 1 + speed / 400;
}
```

A sound is freed, and its voices stop, once nothing refers to it: keep it in a field. A voice needs no keeping: one that nobody refers to plays to the end. WAV files can be PCM of 8 to 32 bits or float, mono or stereo. The desktop runtime plays with ALSA; `CHERRY_AUDIO=0` keeps the device closed, and on a machine with no sound everything works and nothing is heard (`Audio.isAvailable`). On the web it is Web Audio, which the browser lets play from the first key or click.

The `examples/` folder has complete programs: a 3D cube, an Asteroids clone, a GUI demo and `tinylink`, a platformer with sprites, tilesets, rooms and a boss.

## On the web

`cherry build game.as --target=web --embed-data assets -o game-web` writes a folder:

| File | What it is |
|---|---|
| `index.html` | the page: a canvas that fills the window, a loading bar, and the call that starts the program |
| `cherry.js` | the runtime for the browser: the same natives the desktop runtime has, in JavaScript |
| `game.wasm` | the program |
| `game.data` | the files given with `--embed-data`, with the list of where each one is |

`--embed-data` takes a file or a folder and can be repeated. The files are in the file system of the program under the path they were given, as the program reads them from the folder it runs in on the desktop: `--embed-data assets` gives `assets/ship.png`. A path outside of the folder you build from (`..` or absolute) is refused.

Serve the folder with any static server (a page cannot load a module from `file://`), for example `python3 -m http.server -d game-web`, and open it.

The program is the same module the desktop runs; the runtime binds what it imports to the browser:

| | On the web |
|---|---|
| the window | `canvas#cherry-canvas`, as big as the page, with the pixels of the display (`Window.dpiScale` is the device pixel ratio); `Window.width` and `height` follow it and the resize event comes when it changes. Fullscreen and `Mouse.lock` need a gesture, so they happen at the next key or click |
| input | the keyboard has the codes of the desktop runtime, the mouse and the touch screen (as the left button) are in canvas pixels, `Keyboard.nextChar` has what was typed, and files dropped on the page are in `Window.droppedFiles` |
| graphics | `OpenGL` is WebGL 2, so shaders are `#version 300 es`, as on the desktop |
| sound | `cherry.audio` is Web Audio; the browser starts it at the first key or click |
| files | `FS` works on a file system in memory. The files of `--embed-data` are in it from the start. What the program writes is kept in the IndexedDB of the page, so a save is there on the next visit; `FS.temp` is not kept |
| closing | the close request event comes when the page is about to be left (`Window.cancelClose` asks the browser to confirm), and the close event when it is gone, to save |
| not there | processes and the native file dialogs: the natives that are missing fail when called, with their name |

A page that starts the program by hand calls `Cherry.start({ wasm: "game.wasm", title: "game", data: "game.data" })`. The data file is the size of the list of files (4 bytes, little endian), the list as JSON (`[[path, offset, size], ...]`, the offsets counting from the first file), and then the files.
