---
title: cherry.graphics
parent: API Reference
nav_order: 5
---

# package `cherry.graphics`

| Name | Kind | Summary |
|---|---|---|
| [Color](#color) | class | RGBA color with components from 0 to 1. |
| [Font](#font) | class | A bitmap font: an atlas image and the glyphs cut from it. |
| [Glyph](#glyph) | class | Where one character sits in a font's atlas and how it is placed. |
| [Image](#image) | class | A picture in memory: `width` x `height` pixels as RGBA bytes (`data`). |
| [PackItem](#packitem) | class | A rectangle handed to a RectPacker, and where it ended up. |
| [RectPacker](#rectpacker) | class | Packs rectangles into a bin with the MaxRects algorithm (best short side fit). |
| [Renderer2D](#renderer2d) | class | Immediate-mode 2D drawing on a GPU: pixel coordinates with the origin at the top-left corner and y growing downward. |
| [Text](#text) | class | A piece of text laid out with a font: line breaks, word wrapping, alignment, scale, and optional shadow and outline. |

## Color

```as
public class Color
```

RGBA color with components from 0 to 1.

### Properties

| Member | Description |
|---|---|
| `public var r:Number` | Red. |
| `public var g:Number` | Green. |
| `public var b:Number` | Blue. |
| `public var a:Number` | Alpha (opacity). |

### Methods

#### constructor Color

```as
public function Color(r:Number = 1, g:Number = 1, b:Number = 1, a:Number = 1)
```

#### Color.hex

```as
public static function hex(rgb:int, alpha:Number = 1):Color
```

From 0xRRGGBB (and an opacity from 0 to 1).

#### Color.clone

```as
public function clone():Color
```

A copy.

#### Color.lerp

```as
public function lerp(other:Color, t:Number):Color
```

The color `t` of the way from this one to `other` (0 is this, 1 is `other`).

#### Color.set

```as
public function set(r:Number, g:Number, b:Number, a:Number = 1):Color
```

Sets the components and returns this color.

## Font

```as
public class Font
```

A bitmap font: an atlas image and the glyphs cut from it. It is plain data, built and measured without a GPU; `Renderer2D` is what
puts it on the screen. `Font.standard()` is the one that comes with Cherry; `Font.load` reads the text format of BMFont
(a `.fnt` file and its page image).

<pre>
var font:Font = Font.load("assets/mono.fnt");
gfx.print(font, "score: " + score, 10, 10);
</pre>

### Properties

| Member | Description |
|---|---|
| `public var size:int` | The size the glyphs were drawn at, in pixels. |
| `public var lineHeight:int` | Distance between two lines, in pixels. |
| `public var base:int` | Distance from the top of a line to the baseline. |
| `public var image:Image` | The atlas. |

### Methods

#### constructor Font

```as
public function Font(image:Image, size:int, lineHeight:int, base:int)
```

#### Font.standard

```as
public static function standard():Font
```

The default font: DejaVu Sans, anti-aliased, ASCII and Latin-1.

#### Font.load

```as
public static function load(path:String):Font
```

Reads a BMFont text file (`.fnt`); the page image is read from the same folder.

#### Font.parse

```as
public static function parse(text:String, image:Image):Font
```

Builds a font from the text of a BMFont file and its page image.

#### Font.glyph

```as
public function glyph(code:int):Glyph
```

The glyph for a character code, or null when the font has none.

#### Font.kerning

```as
public function kerning(first:int, second:int):int
```

How much closer (negative) or farther the second character goes after the first.

#### Font.addGlyph

```as
public function addGlyph(id:int, x:int, y:int, width:int, height:int, xoffset:int, yoffset:int, xadvance:int):void
```

Registers a glyph.

#### Font.addKerning

```as
public function addKerning(first:int, second:int, amount:int):void
```

Registers a kerning pair.

#### Font.measure

```as
public function measure(text:String, scale:Number = 1):Number
```

Width in pixels of the widest line of `text` at `scale`.

#### Font.lineWidth

```as
public function lineWidth(line:String):Number
```

Width in pixels of one line at scale 1.

#### Font.dispose

```as
public function dispose():void
```

Frees the atlas.

## Glyph

```as
public class Glyph
```

Where one character sits in a font's atlas and how it is placed.

### Properties

| Member | Description |
|---|---|
| `public var x:int` | Position and size in the atlas, in pixels. |
| `public var y:int` |  |
| `public var width:int` |  |
| `public var height:int` |  |
| `public var xoffset:int` | Offset from the pen position (the top-left of the line) to the top-left of the glyph. |
| `public var yoffset:int` |  |
| `public var xadvance:int` | How far the pen moves after the glyph. |

### Methods

#### constructor Glyph

```as
public function Glyph()
```

## Image

```as
public class Image
```

A picture in memory: `width` x `height` pixels as RGBA bytes (`data`). Nothing here touches the GPU; make a
`Texture` from `data.pointer` to draw it.

<pre>
var image:Image = Image.load("hero.png");
var texture:Texture = new Texture(gpu, image.data.pointer, image.width, image.height);
</pre>

### Properties

| Member | Description |
|---|---|
| `public var width:int` | Width in pixels. |
| `public var height:int` | Height in pixels. |
| `public var data:ByteArray` | 4 bytes per pixel (red, green, blue, alpha), row after row from the top. |

### Methods

#### constructor Image

```as
public function Image(width:int, height:int)
```

A transparent black image.

#### Image.load

```as
public static function load(path:String):Image
```

Reads a PNG file.

#### Image.dispose

```as
public function dispose():void
```

Frees the pixels.

#### Image.decodePng

```as
public static function decodePng(src:ByteArray):Image
```

Decodes a PNG (8 bits per channel: gray, gray with alpha, RGB, RGBA or palette; not interlaced).
Throws an Error that says what is wrong or unsupported.

## PackItem

```as
public class PackItem
```

A rectangle handed to a RectPacker, and where it ended up.

### Properties

| Member | Description |
|---|---|
| `public var x:int` | Position in the bin; valid when `placed`. |
| `public var y:int` |  |
| `public var width:int` | Size in the bin: the requested size, swapped when `rotated`. |
| `public var height:int` |  |
| `public var sourceWidth:int` | The size that was requested. |
| `public var sourceHeight:int` |  |
| `public var tag:*` | Whatever the caller wants to know the rectangle by: a name, an image, an index. |
| `public var rotated:Boolean` | True when the packer turned the rectangle a quarter turn to make it fit. |
| `public var placed:Boolean` | False until pack() finds room for it. |

### Methods

#### constructor PackItem

```as
public function PackItem(width:int, height:int, tag:* = null)
```

#### PackItem.right

```as
public function get right():int
```

Right edge (exclusive).

#### PackItem.bottom

```as
public function get bottom():int
```

Bottom edge (exclusive).

## RectPacker

```as
public class RectPacker
```

Packs rectangles into a bin with the MaxRects algorithm (best short side fit). It only deals with
positions and sizes: build a sprite sheet by copying each image to the position of its item.

<pre>
var packer:RectPacker = new RectPacker();
packer.padding = 1;
packer.add(32, 48, "hero");
packer.add(16, 16, "coin");
if (!packer.pack()) { throw new Error("sheet too big"); }
// packer.width x packer.height is the size of the sheet, packer.items hold the positions
</pre>

### Properties

| Member | Description |
|---|---|
| `public var maxWidth:int = 4096` | The largest bin pack() may grow to. |
| `public var maxHeight:int = 4096` |  |
| `public var padding:int` | Empty space kept between rectangles (and between them and the bin's far edges). |
| `public var allowRotation:Boolean` | Allow turning rectangles a quarter turn when it makes them fit better. |
| `public var powerOfTwo:Boolean` | Make the size of the bin a power of two. |
| `public var width:int` | Size of the bin after pack(): the smallest that holds every placed rectangle. |
| `public var height:int` |  |
| `public var items:Array = ...` | Every rectangle, in the order they were added. |

### Methods

#### RectPacker.add

```as
public function add(width:int, height:int, tag:* = null):PackItem
```

Adds a rectangle to pack; the returned item is filled in by pack().

#### RectPacker.clear

```as
public function clear():void
```

Forgets every rectangle.

#### RectPacker.find

```as
public function find(tag:*):PackItem
```

The item added with this tag, or null.

#### RectPacker.unplaced

```as
public function get unplaced():Array
```

The rectangles that did not fit.

#### RectPacker.occupancy

```as
public function get occupancy():Number
```

Share of the bin covered by rectangles, 0 to 1.

#### RectPacker.pack

```as
public function pack():Boolean
```

Places every rectangle in the smallest bin it can find, growing from a size that matches the total area
up to maxWidth x maxHeight. Returns true when everything fit; otherwise the rectangles that did not are in
`unplaced` and the others are placed in the largest bin.

#### RectPacker.packInto

```as
public function packInto(binWidth:int, binHeight:int):Boolean
```

Places the rectangles in a bin of exactly this size (nothing grows); true when everything fit.

#### constructor RectPacker

```as
public function RectPacker()
```

## Renderer2D

```as
public class Renderer2D
```

Immediate-mode 2D drawing on a GPU: pixel coordinates with the origin at the top-left corner and y growing downward.
Call `begin()` at the start of a frame (or after selecting a render target); what is drawn is shown when the frame ends.
The color, line width, blend mode, shader and transform apply to everything drawn after they are set.

<pre>
gfx.begin();
gfx.clear(Color.hex(0x202030));
gfx.setColor(Color.hex(0xffcc00));
gfx.roundRect(20, 20, 200, 60, 12);
gfx.setColor(new Color(1, 1, 1));
gfx.print(Font.standard(), "hello", 36, 36);
</pre>

### Methods

#### constructor Renderer2D

```as
public function Renderer2D(gpu:GPU)
```

#### Renderer2D.gpu

```as
public function get gpu():GPU
```

The device it draws on.

#### Renderer2D.begin

```as
public function begin():void
```

Starts 2D drawing: a pixel projection for the window (or the render target), no transform, no texture, a white color and a line width of 1.

#### Renderer2D.clear

```as
public function clear(c:Color):void
```

Clears the frame with a color.

#### Renderer2D.setColor

```as
public function setColor(c:Color):void
```

state

Sets the color of what is drawn next (it also tints textures and text).

#### Renderer2D.color

```as
public function color(r:Number, g:Number, b:Number, a:Number = 1):void
```

Sets the color from components between 0 and 1.

#### Renderer2D.colorHex

```as
public function colorHex(rgb:int, a:Number = 1):void
```

Sets the color from 0xRRGGBB and an opacity between 0 and 1.

#### Renderer2D.getColor

```as
public function getColor():Color
```

The current color.

#### Renderer2D.lineWidth

```as
public function get lineWidth():Number
```

Thickness in pixels of lines and outlines.

#### Renderer2D.lineWidth

```as
public function set lineWidth(v:Number):void
```

#### Renderer2D.setBlend

```as
public function setBlend(mode:int):void
```

Selects how what is drawn next is mixed into the frame (`GPU.BLEND_*`).

#### Renderer2D.setShader

```as
public function setShader(shader:Shader):void
```

Runs what is drawn next through a shader; null goes back to the default one.

#### Renderer2D.scissor

```as
public function scissor(x:int, y:int, w:int, h:int):void
```

Restricts drawing to a rectangle of the window or target, in pixels (the transform does not apply).

#### Renderer2D.noScissor

```as
public function noScissor():void
```

Lifts the restriction of `scissor`.

#### Renderer2D.push

```as
public function push():void
```

transform

Saves the transform.

#### Renderer2D.pop

```as
public function pop():void
```

Restores the saved transform.

#### Renderer2D.resetTransform

```as
public function resetTransform():void
```

Removes the transform.

#### Renderer2D.translate

```as
public function translate(x:Number, y:Number):void
```

Moves what is drawn next.

#### Renderer2D.rotate

```as
public function rotate(angle:Number):void
```

Rotates what is drawn next by `angle` radians around the origin.

#### Renderer2D.scale

```as
public function scale(x:Number, y:Number):void
```

Scales what is drawn next.

#### Renderer2D.rect

```as
public function rect(x:Number, y:Number, w:Number, h:Number):void
```

filled shapes

Filled rectangle.

#### Renderer2D.gradientRect

```as
public function gradientRect(x:Number, y:Number, w:Number, h:Number, topLeft:Color, topRight:Color, bottomRight:Color, bottomLeft:Color):void
```

Filled rectangle with the corners colored (top-left, top-right, bottom-right, bottom-left); the current color is kept.

#### Renderer2D.roundRect

```as
public function roundRect(x:Number, y:Number, w:Number, h:Number, radius:Number, segments:int = 0):void
```

Filled rectangle with rounded corners of radius `radius`.

#### Renderer2D.triangle

```as
public function triangle(x1:Number, y1:Number, x2:Number, y2:Number, x3:Number, y3:Number):void
```

Filled triangle.

#### Renderer2D.circle

```as
public function circle(cx:Number, cy:Number, radius:Number, segments:int = 0):void
```

Filled circle; `segments` 0 picks a number that looks round for the radius.

#### Renderer2D.ellipse

```as
public function ellipse(cx:Number, cy:Number, rx:Number, ry:Number, segments:int = 0):void
```

Filled ellipse.

#### Renderer2D.pie

```as
public function pie(cx:Number, cy:Number, radius:Number, from:Number, to:Number, segments:int = 0):void
```

Filled pie slice from angle `from` to `to` (radians, clockwise from the right).

#### Renderer2D.polygon

```as
public function polygon(points:Array):void
```

Filled convex polygon from a flat list of coordinates: [x0, y0, x1, y1, ...].

#### Renderer2D.point

```as
public function point(x:Number, y:Number):void
```

lines and outlines

A point of the current line width.

#### Renderer2D.line

```as
public function line(x1:Number, y1:Number, x2:Number, y2:Number):void
```

Line segment.

#### Renderer2D.polyline

```as
public function polyline(points:Array, closed:Boolean = false):void
```

Connected segments through a flat list of coordinates; `closed` also joins the last point to the first.

#### Renderer2D.polygonLines

```as
public function polygonLines(points:Array):void
```

Outline of a polygon.

#### Renderer2D.rectLines

```as
public function rectLines(x:Number, y:Number, w:Number, h:Number):void
```

Rectangle outline.

#### Renderer2D.roundRectLines

```as
public function roundRectLines(x:Number, y:Number, w:Number, h:Number, radius:Number, segments:int = 0):void
```

Outline of a rectangle with rounded corners.

#### Renderer2D.triangleLines

```as
public function triangleLines(x1:Number, y1:Number, x2:Number, y2:Number, x3:Number, y3:Number):void
```

Triangle outline.

#### Renderer2D.circleLines

```as
public function circleLines(cx:Number, cy:Number, radius:Number, segments:int = 0):void
```

Circle outline.

#### Renderer2D.ellipseLines

```as
public function ellipseLines(cx:Number, cy:Number, rx:Number, ry:Number, segments:int = 0):void
```

Ellipse outline.

#### Renderer2D.arcLines

```as
public function arcLines(cx:Number, cy:Number, radius:Number, from:Number, to:Number, segments:int = 0):void
```

Arc outline from angle `from` to `to` (radians, clockwise from the right).

#### Renderer2D.texture

```as
public function texture(tex:Texture, x:Number, y:Number, scale:Number = 1):void
```

textures

Draws `tex` with its top-left corner at (x, y), scaled by `scale`.

#### Renderer2D.textureRegion

```as
public function textureRegion(tex:Texture, sx:Number, sy:Number, sw:Number, sh:Number, x:Number, y:Number, scale:Number = 1):void
```

Draws the part (sx, sy, sw, sh) of `tex` at (x, y), scaled by `scale`.

#### Renderer2D.textureRect

```as
public function textureRect(tex:Texture, sx:Number, sy:Number, sw:Number, sh:Number, dx:Number, dy:Number, dw:Number, dh:Number):void
```

Stretches the part (sx, sy, sw, sh) of `tex` over the rectangle (dx, dy, dw, dh); a negative size mirrors it.

#### Renderer2D.textureEx

```as
public function textureEx(tex:Texture, x:Number, y:Number, rotation:Number = 0, sx:Number = 1, sy:Number = 1, ox:Number = 0, oy:Number = 0):void
```

Draws `tex` at (x, y) turned by `rotation` radians and scaled around the point (ox, oy) of the texture.

#### Renderer2D.nineSlice

```as
public function nineSlice(tex:Texture, sx:Number, sy:Number, sw:Number, sh:Number, left:Number, top:Number, right:Number, bottom:Number, dx:Number, dy:Number, dw:Number, dh:Number):void
```

Draws a stretchable frame: the part (sx, sy, sw, sh) of `tex` is cut in nine by the borders (left, top, right, bottom)
and fills (dx, dy, dw, dh), the corners keeping their size.

#### Renderer2D.print

```as
public function print(font:Font, text:String, x:Number, y:Number, scale:Number = 1):void
```

text

Draws `text` with the top-left corner at (x, y); "\n" starts a new line.

#### Renderer2D.text

```as
public function text(t:Text, x:Number, y:Number):void
```

Draws a laid out `Text` with the top-left corner at (x, y), with its shadow and outline when it has them.

#### Renderer2D.gui

```as
public function gui(g:GUI):void
```

Draws the windows of a finished `GUI` frame (its `commands`). The color, line width and clip are restored afterwards.

#### Renderer2D.unload

```as
public function unload(font:Font):void
```

Frees the texture this renderer made for a font (it is made again if the font is drawn again).

## Text

```as
public class Text
```

A piece of text laid out with a font: line breaks, word wrapping, alignment, scale, and optional shadow and outline.
It measures itself (`width`, `height`) and is drawn by `Renderer2D.text`; the layout is redone only when something changes.

<pre>
var t:Text = new Text(font, "A long line that has to wrap", 200, Text.CENTER);
t.shadow = new Color(0, 0, 0, 0.6);
gfx.setColor(new Color(1, 1, 1));
gfx.text(t, 20, 20);
</pre>

### Properties

| Member | Description |
|---|---|
| `public static const LEFT:int = 0` | Alignment: lines start at the left edge. |
| `public static const CENTER:int = 1` | Alignment: lines are centered. |
| `public static const RIGHT:int = 2` | Alignment: lines end at the right edge. |
| `public var font:Font` | The font. |
| `public var shadow:Color` | Color of the shadow, or null for none. |
| `public var shadowX:Number = 1` | How far the shadow is from the text. |
| `public var shadowY:Number = 1` |  |
| `public var outline:Color` | Color of the outline, or null for none. |
| `public var outlineSize:Number = 1` | Thickness of the outline in pixels. |

### Methods

#### constructor Text

```as
public function Text(font:Font, text:String = "", wrap:Number = 0, align:int = 0, scale:Number = 1)
```

#### Text.text

```as
public function get text():String
```

The text; "\n" starts a new line.

#### Text.text

```as
public function set text(v:String):void
```

#### Text.wrap

```as
public function get wrap():Number
```

Width in pixels at which lines wrap, or 0 to wrap only at "\n".

#### Text.wrap

```as
public function set wrap(v:Number):void
```

#### Text.align

```as
public function get align():int
```

LEFT, CENTER or RIGHT: how lines sit inside the wrap width (or inside the widest line).

#### Text.align

```as
public function set align(v:int):void
```

#### Text.scale

```as
public function get scale():Number
```

Size relative to the font's own size.

#### Text.scale

```as
public function set scale(v:Number):void
```

#### Text.width

```as
public function get width():Number
```

Width of the text box in pixels: the wrap width, or the widest line.

#### Text.height

```as
public function get height():Number
```

Height in pixels.

#### Text.lineCount

```as
public function get lineCount():int
```

Number of lines after wrapping.

#### Text.line

```as
public function line(i:int):String
```

The text of one line after wrapping.

#### Text.lineOffset

```as
public function lineOffset(i:int):Number
```

Where line `i` starts, from the left edge of the text box, given the alignment.

