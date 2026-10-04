# Cherry 🍒

Cherry is **ActionScript 3, minus the Adobe toolchain**: a compiler that turns `.as` files into WebAssembly, a small runtime to run them
with a window and a GPU, and its own standard library. The language is a superset of AS3 (classes, interfaces, closures, `Vector.<T>`,
`RegExp`, exceptions, getters and setters, ...); the Flash packages are deliberately not part of it.

It is made for games: write them the way you used to, build a single executable, and distribute it without depending on an old ecosystem.

```as
package {
  public class Main {
    public function Main():void {
      trace("hello from AS3");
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
