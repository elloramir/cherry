## Cherry {{VERSION}} 🍒

Cherry is ActionScript 3 minus the Adobe toolchain: a compiler from `.as` to WebAssembly, a small runtime and its own standard library, made for games.

### Downloads

| System | File |
| --- | --- |
| Linux (x86_64) | `cherry-linux` |
| macOS (universal: Intel and Apple Silicon) | `cherry-macos` |
| Windows (x86_64) | `cherry-windows.exe` |

Each binary is the compiler and the runtime in one. Verify them with `SHA256SUMS`.

### Quick start

```sh
chmod +x cherry-linux                          # Linux and macOS only
./cherry-linux run examples/hello.as           # compile and run
./cherry-linux build game.as --target=desktop  # standalone executable
```

To make a game for another system, put that system's binary in `bin/runtime/` (or pass `--runtime <file>`) and use
`--platform=windows|macos|linux`. See the [documentation](https://elloramir.github.io/cherry/getting-started.html).

### What's changed
