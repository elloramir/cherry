---
title: cherry.system
parent: API Reference
nav_order: 10
---

# package `cherry.system`

| Name | Kind | Summary |
|---|---|---|
| [Keyboard](#keyboard) | class | The keyboard of a window (`Window.keyboard`), and the key codes (same values as AS3). |
| [Mouse](#mouse) | class | The mouse over a window (`Window.mouse`). |
| [Window](#window) | class | Base class of a game: extend it, open a window in the constructor and override the callbacks. |

## Keyboard

```as
public class Keyboard
```

The keyboard of a window (`Window.keyboard`), and the key codes (same values as AS3).

### Properties

| Member | Description |
|---|---|
| `public static const BACKSPACE:int = 8` |  |
| `public static const TAB:int = 9` |  |
| `public static const ENTER:int = 13` |  |
| `public static const SHIFT:int = 16` |  |
| `public static const CONTROL:int = 17` |  |
| `public static const ALT:int = 18` |  |
| `public static const PAUSE:int = 19` |  |
| `public static const CAPS_LOCK:int = 20` |  |
| `public static const ESCAPE:int = 27` |  |
| `public static const SPACE:int = 32` |  |
| `public static const PAGE_UP:int = 33` |  |
| `public static const PAGE_DOWN:int = 34` |  |
| `public static const END:int = 35` |  |
| `public static const HOME:int = 36` |  |
| `public static const LEFT:int = 37` |  |
| `public static const UP:int = 38` |  |
| `public static const RIGHT:int = 39` |  |
| `public static const DOWN:int = 40` |  |
| `public static const INSERT:int = 45` |  |
| `public static const DELETE_KEY:int = 46` |  |
| `public static const NUM_0:int = 48` |  |
| `public static const NUM_1:int = 49` |  |
| `public static const NUM_2:int = 50` |  |
| `public static const NUM_3:int = 51` |  |
| `public static const NUM_4:int = 52` |  |
| `public static const NUM_5:int = 53` |  |
| `public static const NUM_6:int = 54` |  |
| `public static const NUM_7:int = 55` |  |
| `public static const NUM_8:int = 56` |  |
| `public static const NUM_9:int = 57` |  |
| `public static const A:int = 65` |  |
| `public static const B:int = 66` |  |
| `public static const C:int = 67` |  |
| `public static const D:int = 68` |  |
| `public static const E:int = 69` |  |
| `public static const F:int = 70` |  |
| `public static const G:int = 71` |  |
| `public static const H:int = 72` |  |
| `public static const I:int = 73` |  |
| `public static const J:int = 74` |  |
| `public static const K:int = 75` |  |
| `public static const L:int = 76` |  |
| `public static const M:int = 77` |  |
| `public static const N:int = 78` |  |
| `public static const O:int = 79` |  |
| `public static const P:int = 80` |  |
| `public static const Q:int = 81` |  |
| `public static const R:int = 82` |  |
| `public static const S:int = 83` |  |
| `public static const T:int = 84` |  |
| `public static const U:int = 85` |  |
| `public static const V:int = 86` |  |
| `public static const W:int = 87` |  |
| `public static const X:int = 88` |  |
| `public static const Y:int = 89` |  |
| `public static const Z:int = 90` |  |
| `public static const LEFT_WINDOW:int = 91` |  |
| `public static const RIGHT_WINDOW:int = 92` |  |
| `public static const NUM_0_PAD:int = 96` |  |
| `public static const NUM_1_PAD:int = 97` |  |
| `public static const NUM_2_PAD:int = 98` |  |
| `public static const NUM_3_PAD:int = 99` |  |
| `public static const NUM_4_PAD:int = 100` |  |
| `public static const NUM_5_PAD:int = 101` |  |
| `public static const NUM_6_PAD:int = 102` |  |
| `public static const NUM_7_PAD:int = 103` |  |
| `public static const NUM_8_PAD:int = 104` |  |
| `public static const NUM_9_PAD:int = 105` |  |
| `public static const MULTIPLY:int = 106` |  |
| `public static const PLUS:int = 107` |  |
| `public static const MINUS:int = 109` |  |
| `public static const DECIMAL:int = 110` |  |
| `public static const DIVIDE:int = 111` |  |
| `public static const F1:int = 112` |  |
| `public static const F2:int = 113` |  |
| `public static const F3:int = 114` |  |
| `public static const F4:int = 115` |  |
| `public static const F5:int = 116` |  |
| `public static const F6:int = 117` |  |
| `public static const F7:int = 118` |  |
| `public static const F8:int = 119` |  |
| `public static const F9:int = 120` |  |
| `public static const F10:int = 121` |  |
| `public static const F11:int = 122` |  |
| `public static const F12:int = 123` |  |
| `public static const NUM_LOCK:int = 144` |  |
| `public static const SCROLL_LOCK:int = 145` |  |

### Methods

#### constructor Keyboard

```as
public function Keyboard(window:int)
```

The keyboard of the window with this handle; a program gets it from `Window.keyboard`.

#### Keyboard.isDown

```as
public function isDown(code:int):Boolean
```

True while the key with this code is held.

## Mouse

```as
public class Mouse
```

The mouse over a window (`Window.mouse`).

### Methods

#### constructor Mouse

```as
public function Mouse(window:int)
```

The mouse of the window with this handle; a program gets it from `Window.mouse`.

#### Mouse.x

```as
public function get x():Number
```

Cursor x in window pixels.

#### Mouse.y

```as
public function get y():Number
```

Cursor y in window pixels.

#### Mouse.isDown

```as
public function isDown(button:int):Boolean
```

True while the button (0 left, 1 right, 2 middle) is held.

#### Mouse.wheelX

```as
public function get wheelX():Number
```

Wheel turned sideways since the previous frame (positive to the right).

#### Mouse.wheelY

```as
public function get wheelY():Number
```

Wheel turned since the previous frame (positive away from the user, up).

## Window

```as
public class Window
```

Base class of a game: extend it, open a window in the constructor and override the callbacks. A window is a handle the runtime gives
it; the `keyboard` and the `mouse` belong to that window, and so does the `GPU` that is made from it. A runtime that cannot open
another window makes `open` throw.

### Methods

#### Window.open

```as
public function open(title:String = "cherry", width:int = 960, height:int = 540):void
```

Opens the window. Throws an Error when the runtime has no room for another one.

#### Window.handle

```as
public function get handle():int
```

The number the runtime gave the window, for what is made from it; -1 until it is open.

#### Window.isOpen

```as
public function get isOpen():Boolean
```

True once the window exists, from `onInit` on; graphics objects need it.

#### Window.keyboard

```as
public function get keyboard():Keyboard
```

The keyboard of the window.

#### Window.mouse

```as
public function get mouse():Mouse
```

The mouse over the window.

#### Window.close

```as
public function close():void
```

Closes the window and ends the program.

#### Window.width

```as
public function width():int
```

Client width in pixels.

#### Window.height

```as
public function height():int
```

Client height in pixels.

#### Window.deltaTime

```as
public function deltaTime():Number
```

Seconds the last frame took; scale movement by it so speed does not depend on the refresh rate.

#### Window.onInit

```as
public function onInit():void
```

Called once after the window is created.

#### Window.onFrame

```as
public function onFrame():void
```

Called every frame; draw here.

#### Window.onEvent

```as
public function onEvent():void
```

Called for input events.

#### Window.onClose

```as
public function onClose():void
```

Called when the window is closing.

#### constructor Window

```as
public function Window()
```

