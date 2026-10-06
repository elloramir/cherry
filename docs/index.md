---
title: Home
nav_order: 1
permalink: /
---

# Cherry
{: .no_toc }

Cherry is **ActionScript 3, minus the Adobe toolchain**: a compiler that turns `.as` files into WebAssembly, a small runtime to run them
with a window and a GPU, and its own standard library. The language is a superset of AS3 (classes, interfaces, closures, `Vector.<T>`,
`RegExp`, exceptions, getters and setters, ...); the Flash packages are deliberately not part of it.

```as
package {
  public class Main {
    public function Main() {
      var names:Array = ["cherry", "plum", "peach"];
      names.sort();
      trace(names.map(function(n:String, i:int, a:Array):String { return n.toUpperCase(); }).join(", "));
    }
  }
}
```

```console
$ cherry run hello.as
CHERRY, PEACH, PLUM
```

## Where to go next

| | |
|---|---|
| [Getting started](getting-started.md) | Build the compiler, run and package a program |
| [Overview](overview.md) | The whole language, top to bottom, with runnable snippets |
| [ActionScript 3](as3.md) | What differs from AS3 and why |
| [Runtime](runtime.md) | Windows, input, drawing and the program lifecycle |
| [API reference](api/) | Every class and function of the standard library, generated from the doc comments |

> This project is designed by humans and generated and maintained by LLMs.
