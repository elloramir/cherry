# Cherry 🍒

Cherry is **ActionScript 3, minus the Adobe toolchain**: a compiler that turns `.as` files into WebAssembly, a small runtime to run them, and its
own standard library. The language is a superset of AS3 (classes, interfaces, closures, `Vector.<T>`, `RegExp`, exceptions, getters and setters, ...);
the Flash packages are deliberately left out.

It is made for games: write them the way you used to, build a single executable, and distribute it without depending on an old ecosystem.

```as
package {
  import cherry.graphics.font.Font;
  import cherry.graphics.Color;
  import cherry.graphics.Batcher;
  import cherry.system.Window;

  public class Main {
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
      gfx.beginFrame();
      gfx.clear(new Color(0.1, 0.1, 0.12));
      gfx.setColor(new Color(1, 0.3, 0.4));
      gfx.print(Font.standard(), "hello world", 200, 200, 4);
      gfx.endFrame();
    }
  }
}
```

```sh
./build.sh                                   # builds bin/cherry
bin/cherry run examples/hello.as             # compile and run
bin/cherry build game.as --target=desktop    # standalone executable
```

Read the [documentation](https://elloramir.github.io/cherry/getting-started.html) for the language overview, the runtime and the standard library reference.
