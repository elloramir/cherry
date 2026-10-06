---
title: cherry.gui
parent: API Reference
nav_order: 8
---

# package `cherry.gui`

| Name | Kind | Summary |
|---|---|---|
| [Command](#command) | class | One drawing instruction produced by a `GUI` frame; `Renderer2D.gui` carries them out. |
| [Container](#container) | class | A window or a panel of a `GUI`: where it is, how far it is scrolled and what it drew (internal state of the GUI). |
| [Dock](#dock) | class | The tree of splits and tabs that a `GUI` docks its windows into (internal state of the GUI). |
| [DockNode](#docknode) | class | A region of the dockspace of a `GUI`: a split in two (`first` and `second`), or a leaf whose windows are tabs. |
| [GUI](#gui) | class | An immediate-mode user interface: every frame the program describes the windows and controls it wants and gets their results back, and the GUI keeps only what it must between frames (which window is on top, where it is, what is scrolled, what has focus). |
| [Layout](#layout) | class | Where the next control goes inside a container or a column (internal state of the GUI). |
| [Style](#style) | class | Sizes, spacing and colors of the controls of a `GUI`. |

## Command

```as
public class Command
```

One drawing instruction produced by a `GUI` frame; `Renderer2D.gui` carries them out.

### Properties

| Member | Description |
|---|---|
| `public static const CLIP:int = 0` | Restricts the following commands to the rectangle (x, y, w, h); a huge one means no restriction. |
| `public static const RECT:int = 1` | A filled rectangle (x, y, w, h) in `color`, its corners rounded by `radius` when that is above 0. |
| `public static const TEXT:int = 2` | `text` with its top-left corner at (x, y), in `font` at `scale`. |
| `public static const ICON:int = 3` | The icon `icon` (one of the `GUI.ICON_*` values) fitted in the rectangle (x, y, w, h). |
| `public var type:int` |  |
| `public var x:Number` |  |
| `public var y:Number` |  |
| `public var w:Number` |  |
| `public var h:Number` |  |
| `public var color:Color` |  |
| `public var text:String` |  |
| `public var font:Font` |  |
| `public var scale:Number` |  |
| `public var icon:int` |  |
| `public var radius:Number = 0` |  |

### Methods

#### constructor Command

```as
public function Command()
```

## Container

```as
public class Container
```

A window or a panel of a `GUI`: where it is, how far it is scrolled and what it drew (internal state of the GUI).

### Properties

| Member | Description |
|---|---|
| `public var id:int` |  |
| `public var rect:Rect = ...` | The whole container, with its title bar. |
| `public var body:Rect = ...` | The area for controls. |
| `public var contentWidth:Number` | Size of what the controls take up, for the scroll bars. |
| `public var contentHeight:Number` |  |
| `public var scrollX:Number` |  |
| `public var scrollY:Number` |  |
| `public var zindex:int` |  |
| `public var open:Boolean` |  |
| `public var root:Boolean` | True for a window: it has its own commands and its own place in the stacking order. |
| `public var commands:Array = ...` |  |
| `public var title:String = ""` | The title the window was last declared with. |
| `public var options:int` | The options the window was last declared with. |
| `public var docked:Boolean` | True while the window is in the dock; `rect` is then given by the dock. |
| `public var floating:Rect` | Where the window was before it was docked, and where it goes back to. |

### Methods

#### constructor Container

```as
public function Container()
```

## Dock

```as
public class Dock
```

The tree of splits and tabs that a `GUI` docks its windows into (internal state of the GUI).

### Properties

| Member | Description |
|---|---|
| `public var root:DockNode` | The node that fills the dockspace; null until something is docked. |

### Methods

#### Dock.create

```as
public function create():DockNode
```

A new leaf, not in the tree.

#### Dock.find

```as
public function find(id:int):DockNode
```

The leaf that holds the window `id`, or null.

#### Dock.parentOf

```as
public function parentOf(n:DockNode):DockNode
```

The split that has `n` as a half, or null.

#### Dock.has

```as
public function has(n:DockNode):Boolean
```

True when `n` is in the tree.

#### Dock.hole

```as
public function hole():DockNode
```

The first leaf with no window, or null.

#### Dock.ids

```as
public function ids():Array
```

The ids of every docked window.

#### Dock.leafAt

```as
public function leafAt(x:Number, y:Number):DockNode
```

The leaf under the point, or null.

#### Dock.split

```as
public function split(n:DockNode, side:int, ratio:Number):DockNode
```

Splits the space of `n` and returns a new empty leaf on `side` (`GUI.DOCK_LEFT`, `DOCK_RIGHT`, `DOCK_TOP` or `DOCK_BOTTOM`) that takes
`ratio` of it. `n` keeps what it held and stays valid, as a leaf or as the whole region when it is a split.

#### Dock.add

```as
public function add(n:DockNode, id:int):void
```

Adds the window `id` to the leaf `n` as a tab (taking it from the leaf it was in). The first tab of a leaf is the open one.

#### Dock.remove

```as
public function remove(id:int):void
```

Takes the window `id` out of its leaf; a leaf left empty goes away (the root stays).

#### Dock.layout

```as
public function layout(area:Rect, gap:Number, min:Number):void
```

Fits the tree in `area`, `gap` between the halves of a split, each half at least `min` wide when there is room.

#### Dock.gap

```as
public function gap(n:DockNode, size:Number):Rect
```

The gap between the halves of the split `n`.

#### constructor Dock

```as
public function Dock()
```

## DockNode

```as
public class DockNode
```

A region of the dockspace of a `GUI`: a split in two (`first` and `second`), or a leaf whose windows are tabs.

### Properties

| Member | Description |
|---|---|
| `public var id:int` | Identifies the node (used for the ids of its controls). |
| `public var first:DockNode` | The halves of a split; null in a leaf. |
| `public var second:DockNode` |  |
| `public var columns:Boolean` | True when `first` is left of `second`, false when it is above. |
| `public var ratio:Number = 0.5` | The share of the split that `first` takes, from 0 to 1. |
| `public var rect:Rect = ...` | Where the node was in the last frame. |
| `public var windows:Array = ...` | The ids of the windows of a leaf, one per tab. |
| `public var active:int` | The id of the window whose tab is open. |

### Methods

#### DockNode.leaf

```as
public function get leaf():Boolean
```

True when the node holds windows instead of a split.

#### constructor DockNode

```as
public function DockNode()
```

## GUI

```as
public class GUI
```

An immediate-mode user interface: every frame the program describes the windows and controls it wants and gets their results back,
and the GUI keeps only what it must between frames (which window is on top, where it is, what is scrolled, what has focus).
It draws nothing: a frame produces a list of `Command` that `Renderer2D.gui` carries out.
It is an adaptation of [microui](https://github.com/rxi/microui) by rxi (MIT).

<pre>
gui.poll(window);
gui.begin();
if (gui.beginWindow("Settings", 20, 20, 240, 180)) {
  gui.row([120, -1]);
  gui.label("volume");
  volume = gui.slider("volume", volume, 0, 100, 1, 0);
  if (gui.button("Quit")) { quit(); }
  gui.endWindow();
}
gui.end();
gfx.gui(gui);
</pre>

Windows can be docked. `enableDocking(window)` makes an invisible window the size of the program's window, the dockspace, that the
windows dock into: a window dragged by its title can be dropped on it as a tab, beside another window or on any of its edges, and the
splits between docked windows can be dragged. What no window takes stays free (`dockCenter`) for the program to draw in. A program sets
up the first layout with `dockRoot`, `dockSplit` and `dockWindow`.

The controls must be inside a window (or a panel inside one). Feed the input with `poll(window)`, or with the `mouse*`, `key*` and
`typed` methods when the program has events of its own.

### Properties

| Member | Description |
|---|---|
| `public static const ICON_CLOSE:int = 1` | Icons for `Command.icon`. |
| `public static const ICON_CHECK:int = 2` |  |
| `public static const ICON_COLLAPSED:int = 3` |  |
| `public static const ICON_EXPANDED:int = 4` |  |
| `public static const ALIGN_CENTER:int = 1` | Options: how a control looks and acts. |
| `public static const ALIGN_RIGHT:int = 2` |  |
| `public static const NO_INTERACT:int = 4` |  |
| `public static const NO_FRAME:int = 8` |  |
| `public static const NO_RESIZE:int = 16` |  |
| `public static const NO_SCROLL:int = 32` |  |
| `public static const NO_CLOSE:int = 64` |  |
| `public static const NO_TITLE:int = 128` |  |
| `public static const HOLD_FOCUS:int = 256` |  |
| `public static const AUTO_SIZE:int = 512` |  |
| `public static const POPUP:int = 1024` |  |
| `public static const CLOSED:int = 2048` |  |
| `public static const EXPANDED:int = 4096` |  |
| `public static const NO_DOCK:int = 8192` |  |
| `public static const DOCK_CENTER:int = 0` | Sides of a dock region, for `dockSplit`; `DOCK_CENTER` adds a tab. |
| `public static const DOCK_LEFT:int = 1` |  |
| `public static const DOCK_RIGHT:int = 2` |  |
| `public static const DOCK_TOP:int = 3` |  |
| `public static const DOCK_BOTTOM:int = 4` |  |
| `public static const LEFT:int = 1` | Mouse buttons. |
| `public static const RIGHT:int = 2` |  |
| `public static const MIDDLE:int = 4` |  |
| `public static const KEY_SHIFT:int = 1` | Keys the controls understand, for `keyDown` and `keyUp`. |
| `public static const KEY_CTRL:int = 2` |  |
| `public static const KEY_ALT:int = 4` |  |
| `public static const KEY_BACKSPACE:int = 8` |  |
| `public static const KEY_RETURN:int = 16` |  |
| `public var style:Style` | Sizes, spacing and colors. |
| `public var commands:Array = ...` | The drawing instructions of the last finished frame, bottom window first. |
| `public var changed:Boolean` | True when the last control changed its value (checkbox, slider, number, textbox). |
| `public var submitted:Boolean` | True when the last textbox was confirmed with Enter. |
| `public var lastRect:Rect = ...` | The rectangle given to the last control. |
| `public var dockMargin:Number = 0` | Space kept free around the dockspace that follows the window (for a menu bar, say). |

### Methods

#### constructor GUI

```as
public function GUI(font:Font)
```

#### GUI.mouseMove

```as
public function mouseMove(x:Number, y:Number):void
```

input

The mouse is at (x, y).

#### GUI.mouseDown

```as
public function mouseDown(x:Number, y:Number, button:int):void
```

A mouse button (LEFT, RIGHT or MIDDLE) went down at (x, y).

#### GUI.mouseUp

```as
public function mouseUp(x:Number, y:Number, button:int):void
```

A mouse button went up at (x, y).

#### GUI.scroll

```as
public function scroll(dx:Number, dy:Number):void
```

The wheel turned.

#### GUI.keyDown

```as
public function keyDown(key:int):void
```

A key (KEY_*) went down.

#### GUI.keyUp

```as
public function keyUp(key:int):void
```

A key (KEY_*) went up.

#### GUI.typed

```as
public function typed(text:String):void
```

Text was typed.

#### GUI.poll

```as
public function poll(window:Window):void
```

Reads the mouse and the keyboard of a window; call it once per frame, before `begin`.

#### GUI.begin

```as
public function begin():void
```

frame

Starts a frame.

#### GUI.end

```as
public function end():void
```

Ends the frame and builds `commands`.

#### GUI.getId

```as
public function getId(name:String):int
```

ids

The id of `name` inside the current id scope; two controls with the same label share an id, so scope them with `pushId`.

#### GUI.pushId

```as
public function pushId(name:String):void
```

Starts an id scope.

#### GUI.popId

```as
public function popId():void
```

Ends an id scope.

#### GUI.row

```as
public function row(widths:Array, height:Number = 0):void
```

layout

The next controls go in a row of cells of these widths (0 is the default width, negative is what is left minus that), `height` tall.

#### GUI.width

```as
public function width(w:Number):void
```

Width of the cells that follow when a row has one cell.

#### GUI.height

```as
public function height(h:Number):void
```

Height of the rows that follow.

#### GUI.beginColumn

```as
public function beginColumn():void
```

Starts a column inside the current cell; the controls that follow stack up inside it.

#### GUI.endColumn

```as
public function endColumn():void
```

Ends a column.

#### GUI.setNext

```as
public function setNext(x:Number, y:Number, w:Number, h:Number, relative:Boolean = false):void
```

The next control goes in this rectangle, relative to the container or (when `relative` is false) to the window.

#### GUI.next

```as
public function next():Rect
```

The rectangle for the next control.

#### GUI.drawRect

```as
public function drawRect(r:Rect, color:Color, radius:Number = 0):void
```

drawing helpers (also for custom controls)

A filled rectangle, with rounded corners when `radius` is above 0.

#### GUI.drawBox

```as
public function drawBox(r:Rect, color:Color):void
```

A rectangle's outline, 1 pixel wide, outside the rectangle.

#### GUI.drawText

```as
public function drawText(text:String, x:Number, y:Number, color:Color):void
```

Text with its top-left corner at (x, y).

#### GUI.drawIcon

```as
public function drawIcon(icon:int, r:Rect, color:Color):void
```

An icon (`ICON_*`) fitted in a rectangle.

#### GUI.drawControlFrame

```as
public function drawControlFrame(id:int, r:Rect, slot:int, opt:int = 0):void
```

Fills a control's rectangle with a color slot (`Style.BUTTON`, `Style.BASE`, ...), lighter when hovered, lighter again when focused.

#### GUI.drawControlText

```as
public function drawControlText(text:String, r:Rect, slot:int, opt:int = 0):void
```

Text inside a control's rectangle, aligned by `opt`.

#### GUI.mouseOver

```as
public function mouseOver(r:Rect):Boolean
```

True when the mouse is over the rectangle (and over this window, inside the clip).

#### GUI.updateControl

```as
public function updateControl(id:int, r:Rect, opt:int = 0):void
```

Hover and focus bookkeeping for a control with its own id and rectangle.

#### GUI.setFocus

```as
public function setFocus(id:int):void
```

Gives the focus to a control (0 for none).

#### GUI.hasFocus

```as
public function hasFocus(id:int):Boolean
```

True when the control has the focus.

#### GUI.isHover

```as
public function isHover(id:int):Boolean
```

True when the mouse is over the control.

#### GUI.label

```as
public function label(text:String):void
```

controls

A line of text.

#### GUI.text

```as
public function text(text:String):void
```

A paragraph, wrapped to the width of the container.

#### GUI.button

```as
public function button(label:String, opt:int = 1):Boolean
```

A button; true on the frame it is clicked.

#### GUI.checkbox

```as
public function checkbox(label:String, state:Boolean):Boolean
```

A check box; returns the new state.

#### GUI.slider

```as
public function slider(label:String, value:Number, low:Number, high:Number, step:Number = 0, digits:int = 2, opt:int = 1):Number
```

A slider between `low` and `high`, `step` apart when it is not 0; the text shows the label and the value with `digits` decimals.

#### GUI.number

```as
public function number(label:String, value:Number, step:Number = 1, digits:int = 2, opt:int = 1):Number
```

A number changed by dragging sideways, `step` per pixel; the text shows the label and the value.

#### GUI.textbox

```as
public function textbox(label:String, text:String, opt:int = 0):String
```

A text box; returns the text, edited when it has the focus. `submitted` is true when Enter was pressed.

#### GUI.header

```as
public function header(label:String, opt:int = 0):Boolean
```

A header that opens and closes what follows; true while it is open.

#### GUI.beginTree

```as
public function beginTree(label:String, opt:int = 0):Boolean
```

Like `header`, and what follows is indented; when it returns true, end it with `endTree`.

#### GUI.endTree

```as
public function endTree():void
```

Ends a tree opened by `beginTree`.

#### GUI.beginWindow

```as
public function beginWindow(title:String, x:Number, y:Number, w:Number, h:Number, opt:int = 0):Boolean
```

containers


A window. Returns true while it is open, and then the controls follow and `endWindow` must be called. Its place and size are
(x, y, w, h) the first time; after that the user moves and resizes it.

#### GUI.endWindow

```as
public function endWindow():void
```

Ends a window.

#### GUI.openPopup

```as
public function openPopup(name:String):void
```

Opens the popup `name` at the mouse; show it with `beginPopup`.

#### GUI.beginPopup

```as
public function beginPopup(name:String):Boolean
```

A popup; true while it is open, and then `endPopup` must be called.

#### GUI.endPopup

```as
public function endPopup():void
```

Ends a popup.

#### GUI.beginPanel

```as
public function beginPanel(name:String, opt:int = 0):void
```

A scrolling region inside the window, one cell big; end it with `endPanel`.

#### GUI.endPanel

```as
public function endPanel():void
```

Ends a panel.

#### GUI.bringToFront

```as
public function bringToFront(cnt:Container):void
```

Puts a window in front of the others.

#### GUI.windowNamed

```as
public function windowNamed(name:String):Container
```

The window named `name` of the current id scope (made if it did not exist).

#### GUI.enableDocking

```as
public function enableDocking(window:Window = null):void
```

docking


Turns docking on. With a `window`, the dockspace is that window's whole area (less `dockMargin`) and follows its size, and nothing
else has to be called; without one, call `dockspace` every frame.

#### GUI.disableDocking

```as
public function disableDocking():void
```

Turns docking off: windows are free, and docked ones keep the place they have.

#### GUI.docking

```as
public function get docking():Boolean
```

True while docking is on.

#### GUI.dockspace

```as
public function dockspace(x:Number, y:Number, w:Number, h:Number):void
```

The area where windows dock, (x, y, w, h) in the window of the program, for when `enableDocking` was not given a window. Call it every
frame, after `begin` and before the windows; it draws the tabs and the splitters, and while a window is dragged it shows where the
window would go.

#### GUI.dockRoot

```as
public function dockRoot():DockNode
```

The region that fills the dockspace (made, empty, the first time).

#### GUI.dockCenter

```as
public function dockCenter():Rect
```

The area no docked window takes, the first empty region, for the program to draw in; empty when there is none.

#### GUI.dockSplit

```as
public function dockSplit(node:DockNode, side:int, ratio:Number = 0.5):DockNode
```

Splits the region `node` and returns the new empty leaf on `side` (`DOCK_LEFT`, `DOCK_RIGHT`, `DOCK_TOP` or `DOCK_BOTTOM`), which takes
`ratio` of the space. `node` keeps what it held.

#### GUI.dockWindow

```as
public function dockWindow(title:String, node:DockNode):void
```

Puts the window `title` in the leaf `node` as a tab, taking it out of the region it was in.

#### GUI.undockWindow

```as
public function undockWindow(title:String):void
```

Takes the window `title` out of the dock; it goes back to where it was before it was docked.

#### GUI.isDocked

```as
public function isDocked(title:String):Boolean
```

True when the window `title` is docked.

## Layout

```as
public class Layout
```

Where the next control goes inside a container or a column (internal state of the GUI).

### Properties

| Member | Description |
|---|---|
| `public var body:Rect = ...` |  |
| `public var next:Rect = ...` |  |
| `public var nextRelative:Boolean` |  |
| `public var hasNext:Boolean` |  |
| `public var positionX:Number` |  |
| `public var positionY:Number` |  |
| `public var sizeW:Number` |  |
| `public var sizeH:Number` |  |
| `public var maxX:Number` |  |
| `public var maxY:Number` |  |
| `public var widths:Array = ...` |  |
| `public var items:int = 1` |  |
| `public var itemIndex:int` |  |
| `public var nextRow:Number` |  |
| `public var indent:Number` |  |

### Methods

#### constructor Layout

```as
public function Layout()
```

## Style

```as
public class Style
```

Sizes, spacing and colors of the controls of a `GUI`.

### Properties

| Member | Description |
|---|---|
| `public static const TEXT:int = 0` | Color slots, for `colors`. |
| `public static const BORDER:int = 1` |  |
| `public static const WINDOW_BG:int = 2` |  |
| `public static const TITLE_BG:int = 3` |  |
| `public static const TITLE_TEXT:int = 4` |  |
| `public static const PANEL_BG:int = 5` |  |
| `public static const BUTTON:int = 6` |  |
| `public static const BUTTON_HOVER:int = 7` |  |
| `public static const BUTTON_FOCUS:int = 8` |  |
| `public static const BASE:int = 9` |  |
| `public static const BASE_HOVER:int = 10` |  |
| `public static const BASE_FOCUS:int = 11` |  |
| `public static const SCROLL_BASE:int = 12` |  |
| `public static const SCROLL_THUMB:int = 13` |  |
| `public static const ACCENT:int = 14` |  |
| `public static const ACCENT_HOVER:int = 15` |  |
| `public var font:Font` | The font of every text. |
| `public var textScale:Number = 0.7` | Size of the text relative to the font's own size. |
| `public var radius:Number = 5` | How much a frame's corners are rounded. |
| `public var controlWidth:Number = 96` | Width of a control that has no width of its own. |
| `public var padding:Number = 6` | Space between a control's edge and its content. |
| `public var spacing:Number = 5` | Space between controls. |
| `public var indent:Number = 20` | How far a tree node moves its content. |
| `public var titleHeight:Number = 26` | Height of a window's title bar. |
| `public var tabHeight:Number = 28` | Height of the tab strip of a dock. |
| `public var splitterSize:Number = 6` | Space between the halves of a dock split, the handle that resizes them. |
| `public var dockMin:Number = 80` | Smallest size of a dock region when there is room. |
| `public var scrollbarSize:Number = 10` | Width of a scroll bar. |
| `public var thumbSize:Number = 10` | Smallest size of a slider's handle. |
| `public var colors:Array` | One color per slot above. |

### Methods

#### constructor Style

```as
public function Style(font:Font)
```

#### Style.textHeight

```as
public function get textHeight():Number
```

Height of one line of text.

#### Style.textWidth

```as
public function textWidth(text:String):Number
```

Width of `text`.

