---
title: cherry.system
parent: API Reference
nav_order: 13
---

# package `cherry.system`

| Name | Kind | Summary |
|---|---|---|
| [Keyboard](#keyboard) | class | The keyboard of the window: its state, and the key codes (same values as AS3). |
| [Mouse](#mouse) | class | The mouse over the window. |
| [Perf](#perf) | class | What the program costs, read from the runtime: how many blocks of memory it asks for and gives back, and how big its memory is. |
| [Window](#window) | class | The window of the program, and there is one: everything here is static. |

## Keyboard

```as
public class Keyboard
```

The keyboard of the window: its state, and the key codes (same values as AS3). Nothing to construct, it is all static.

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

#### Keyboard.isDown

```as
public static function isDown(code:int):Boolean
```

True while the key with this code is held.

#### Keyboard.isPressed

```as
public static function isPressed(code:int):Boolean
```

True during the frame in which the key went down (not for a key repeat).

#### Keyboard.isReleased

```as
public static function isReleased(code:int):Boolean
```

True during the frame in which the key was let go.

#### Keyboard.isUp

```as
public static function isUp(code:int):Boolean
```

True while the key is not held.

#### Keyboard.nextChar

```as
public static function nextChar():int
```

The next character typed, as a Unicode code point, or 0 when there is none: call it until it says 0 to take all that was typed
since the last frame. It is what the keyboard layout makes of the keys (accents, shift, other alphabets), which the codes of the keys are not.

#### constructor Keyboard

```as
public function Keyboard()
```

## Mouse

```as
public class Mouse
```

The mouse over the window. Nothing to construct, it is all static.

### Properties

| Member | Description |
|---|---|
| `public static const DEFAULT:int = 0` | Cursor shapes for `cursor`. |
| `public static const ARROW:int = 1` |  |
| `public static const IBEAM:int = 2` |  |
| `public static const CROSSHAIR:int = 3` |  |
| `public static const POINTING_HAND:int = 4` |  |
| `public static const RESIZE_EW:int = 5` |  |
| `public static const RESIZE_NS:int = 6` |  |
| `public static const RESIZE_NWSE:int = 7` |  |
| `public static const RESIZE_NESW:int = 8` |  |
| `public static const RESIZE_ALL:int = 9` |  |
| `public static const NOT_ALLOWED:int = 10` |  |

### Methods

#### Mouse.x

```as
public static function get x():Number
```

Cursor x in window pixels.

#### Mouse.y

```as
public static function get y():Number
```

Cursor y in window pixels.

#### Mouse.isDown

```as
public static function isDown(button:int):Boolean
```

True while the button (0 left, 1 right, 2 middle) is held.

#### Mouse.isPressed

```as
public static function isPressed(button:int):Boolean
```

True during the frame in which the button went down.

#### Mouse.isReleased

```as
public static function isReleased(button:int):Boolean
```

True during the frame in which the button was let go.

#### Mouse.isUp

```as
public static function isUp(button:int):Boolean
```

True while the button is not held.

#### Mouse.deltaX

```as
public static function get deltaX():Number
```

How far the cursor moved sideways since the previous frame, in window pixels. It keeps counting while the mouse is locked.

#### Mouse.deltaY

```as
public static function get deltaY():Number
```

How far the cursor moved up or down since the previous frame.

#### Mouse.show

```as
public static function show():void
```

Shows the cursor over the window.

#### Mouse.hide

```as
public static function hide():void
```

Hides the cursor over the window.

#### Mouse.isHidden

```as
public static function get isHidden():Boolean
```

True while the cursor is hidden.

#### Mouse.lock

```as
public static function lock():void
```

Holds the cursor in the window and hides it, for a mouse that only moves things (a camera): `deltaX` and `deltaY` still tell how much.

#### Mouse.unlock

```as
public static function unlock():void
```

Lets the cursor go.

#### Mouse.isLocked

```as
public static function get isLocked():Boolean
```

True while the cursor is held in the window.

#### Mouse.cursor

```as
public static function get cursor():int
```

The shape of the cursor over the window: one of the constants above.

#### Mouse.cursor

```as
public static function set cursor(value:int):void
```

#### Mouse.wheelX

```as
public static function get wheelX():Number
```

Wheel turned sideways since the previous frame (positive to the right).

#### Mouse.wheelY

```as
public static function get wheelY():Number
```

Wheel turned since the previous frame (positive away from the user, up).

#### constructor Mouse

```as
public function Mouse()
```

## Perf

```as
public class Perf
```

What the program costs, read from the runtime: how many blocks of memory it asks for and gives back, and how big its memory is.
Every `new` of an object, a string or a box is a block, so the allocations of a frame say how much garbage it makes. Use a
`Profiler` to record them frame after frame.

### Methods

#### Perf.allocations

```as
public static function get allocations():Number
```

Blocks allocated since the program started (the count wraps at 4 billion).

#### Perf.frees

```as
public static function get frees():Number
```

Blocks freed since the program started.

#### Perf.liveBlocks

```as
public static function get liveBlocks():Number
```

Blocks in use now.

#### Perf.heapBytes

```as
public static function get heapBytes():Number
```

Bytes the heap has handed out from its first byte to its highest one: what was ever in use at once, rounded up to the blocks.

#### Perf.memoryBytes

```as
public static function get memoryBytes():Number
```

Bytes of memory the program owns (the heap and the rest). It only grows.

#### Perf.now

```as
public static function now():Number
```

Milliseconds since the program started, with fractions.

#### constructor Perf

```as
public function Perf()
```

## Window

```as
public class Window
```

The window of the program, and there is one: everything here is static. Open it in the constructor of the main class and give
it the methods to call, which the runtime calls once the window exists (a method keeps its object, no `bind` is needed).
What is drawn is up to `OpenGL` and `Batcher`, from the init event on.

<pre>
public class Main {
  public function Main() {
    Window.open("hello", 640, 360);
    Window.setFrameEvent(frame);
  }
  private function frame():void {
    if (Keyboard.isPressed(Keyboard.ESCAPE)) { Window.close(); }
  }
}
</pre>

### Methods

#### Window.open

```as
public static function open(title:String = "cherry", width:int = 960, height:int = 540):void
```

Opens the window, which shows once the constructor of the main class returns. Throws an Error when it is already open.

#### Window.isOpen

```as
public static function get isOpen():Boolean
```

True once the window exists, from the init event on.

#### Window.setInitEvent

```as
public static function setInitEvent(callback:Function):void
```

Sets what is called once, after the window is created: the place to load what needs the graphics.

#### Window.setFrameEvent

```as
public static function setFrameEvent(callback:Function):void
```

Sets what is called every frame; draw there.

#### Window.setInputEvent

```as
public static function setInputEvent(callback:Function):void
```

Sets what is called for each input event, after the keyboard and the mouse took it in.

#### Window.setCloseEvent

```as
public static function setCloseEvent(callback:Function):void
```

Sets what is called when the window is closing.

#### Window.setResizeEvent

```as
public static function setResizeEvent(callback:Function):void
```

Sets what is called when the size of the window changed: `width` and `height` have the new one.

#### Window.setFocusEvent

```as
public static function setFocusEvent(callback:Function):void
```

Sets what is called when the window gains or loses the focus, or is minimized or restored (`isFocused`, `isMinimized`).

#### Window.setCloseRequestEvent

```as
public static function setCloseRequestEvent(callback:Function):void
```

Sets what is called when something asks the window to close (its button, `close`). It can call `cancelClose` to keep it open, to ask about unsaved work.

#### Window.setDropEvent

```as
public static function setDropEvent(callback:Function):void
```

Sets what is called when files were dropped on the window: `droppedFiles` has their paths.

#### Window.cancelClose

```as
public static function cancelClose():void
```

Keeps the window open when it was asked to close; only in the close request event.

#### Window.title

```as
public static function get title():String
```

The title of the window.

#### Window.title

```as
public static function set title(text:String):void
```

#### Window.isFullscreen

```as
public static function get isFullscreen():Boolean
```

True while the window fills the screen.

#### Window.toggleFullscreen

```as
public static function toggleFullscreen():void
```

Goes to full screen, or back to a window.

#### Window.isFocused

```as
public static function get isFocused():Boolean
```

True while the window has the focus of the keyboard.

#### Window.isMinimized

```as
public static function get isMinimized():Boolean
```

True while the window is minimized.

#### Window.dpiScale

```as
public static function get dpiScale():Number
```

How many pixels of the window a point of the screen has: 1 on an ordinary display, 2 on a high density one.

#### Window.time

```as
public static function get time():Number
```

Seconds since the window was created.

#### Window.fps

```as
public static function get fps():Number
```

Frames shown each second, averaged over the last half second.

#### Window.vsync

```as
public static function get vsync():Boolean
```

True while frames wait for the display (the default); false shows each one as soon as it is drawn. Without it a program runs as fast as it can: `targetFps` holds it.

#### Window.vsync

```as
public static function set vsync(on:Boolean):void
```

#### Window.targetFps

```as
public static function get targetFps():int
```

Holds the program to this many frames a second by waiting at the end of each; 0 lets it go. It matters without vsync.

#### Window.targetFps

```as
public static function set targetFps(fps:int):void
```

#### Window.clipboard

```as
public static function get clipboard():String
```

The text of the clipboard of the system.

#### Window.clipboard

```as
public static function set clipboard(text:String):void
```

#### Window.droppedFiles

```as
public static function get droppedFiles():Array
```

The paths of the files dropped on the window, in the drop event.

#### Window.close

```as
public static function close():void
```

Closes the window and ends the program.

#### Window.width

```as
public static function get width():int
```

Client width in pixels.

#### Window.height

```as
public static function get height():int
```

Client height in pixels.

#### Window.deltaTime

```as
public static function get deltaTime():Number
```

Seconds between the start of the last frame and the start of this one, as measured (not smoothed); scale movement by it so speed does not depend on the refresh rate.

#### Window.frameMs

```as
public static function get frameMs():Number
```

Milliseconds the previous frame's event took, with the drawing it started: the part of the frame that is the program's.

#### Window.idleMs

```as
public static function get idleMs():Number
```

Milliseconds between the previous frame's end and its next start: showing the frame, waiting for the display, handling events.

#### Window.eventCount

```as
public static function get eventCount():int
```

Input events handled between the two previous frames.

#### Window.frameCount

```as
public static function get frameCount():int
```

Frames shown so far.

#### Window.driverVendor

```as
public static function get driverVendor():String
```

Who made the graphics driver. Needs the graphics: from the init event on.

#### Window.driverName

```as
public static function get driverName():String
```

The graphics driver and the hardware it drives (a name with "llvmpipe" or "software" in it is no graphics card).

#### Window.driverVersion

```as
public static function get driverVersion():String
```

The version of OpenGL ES the driver gives.

#### Window.shadingLanguage

```as
public static function get shadingLanguage():String
```

The version of the shading language.

#### constructor Window

```as
public function Window()
```

