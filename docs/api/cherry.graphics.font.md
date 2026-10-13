---
title: cherry.graphics.font
parent: API Reference
nav_order: 6
---

# package `cherry.graphics.font`

| Name | Kind | Summary |
|---|---|---|
| [Font](#font) | class | A bitmap font: an atlas image and the glyphs cut from it. |
| [Glyph](#glyph) | class | Where one character sits in a font's atlas and how it is placed. |
| [Text](#text) | class | A piece of text laid out with a font: line breaks, word wrapping, alignment, scale, and optional shadow and outline. |
| [TrueType](#truetype) | class | A TrueType font file (.ttf) read for the outlines of its glyphs, which `bake` draws at a pixel size into a `Font`. |

## Font

```as
public class Font
```

A bitmap font: an atlas image and the glyphs cut from it. It is plain data, built and measured without a GPU; `Batcher` is what
puts it on the screen. `Font.standard()` is the one that comes with Cherry; `Font.load` reads the text format of BMFont
(a `.fnt` file and its page image) and `Font.loadTrueType` draws a `.ttf` file at a size.

<pre>
var font:Font = Font.load("assets/mono.fnt");
gfx.setFont(font);
gfx.print("score: " + score, 10, 10);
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

#### Font.loadTrueType

```as
public static function loadTrueType(path:String, size:Number, extraLineGap:int = 0):Font
```

Draws a TrueType file (`.ttf`) at a size, see `TrueType.bake`: `size` is the height of an em in pixels, and the characters are
the printable ASCII ones. `extraLineGap` pixels are added between lines.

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

#### Font.codeAt

```as
public static function codeAt(s:String, i:int):int
```

The character that starts at byte `i` of a string: strings are UTF-8, so one character can take up to four bytes.

#### Font.sizeAt

```as
public static function sizeAt(s:String, i:int):int
```

How many bytes the character that starts at byte `i` takes.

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

## Text

```as
public class Text
```

A piece of text laid out with a font: line breaks, word wrapping, alignment, scale, and optional shadow and outline.
It measures itself (`width`, `height`) and is drawn by `Batcher.text`; the layout is redone only when something changes.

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

## TrueType

```as
public class TrueType
```

A TrueType font file (.ttf) read for the outlines of its glyphs, which `bake` draws at a pixel size into a `Font`. The outlines
are not hinted: at the size a pixel font was drawn for, the glyphs come out crisp. Only fonts with `glyf` outlines work (not
OpenType with CFF), and composite glyphs placed by points are left empty.

<pre>
var font:Font = TrueType.load("fonts/dogica.ttf").bake(8);
gfx.setFont(font);
gfx.print("hello", 10, 10);
</pre>

### Properties

| Member | Description |
|---|---|
| `public var unitsPerEm:int` | Font units in an em. |
| `public var ascent:int` | Distance from the baseline to the top and to the bottom (negative) of the font, in font units. |
| `public var descent:int` |  |
| `public var lineGap:int` | Extra space between lines, in font units. |
| `public var glyphCount:int` | Number of glyphs. |

### Methods

#### TrueType.load

```as
public static function load(path:String):TrueType
```

Reads a font file.

#### TrueType.parse

```as
public static function parse(bytes:ByteArray):TrueType
```

Reads the contents of a font file.

#### TrueType.glyphIndex

```as
public function glyphIndex(code:int):int
```

The glyph that draws the character `code`, or 0 (the "missing" glyph) when the font has none.

#### TrueType.advance

```as
public function advance(glyph:int):int
```

How far the pen moves after the glyph, in font units.

#### TrueType.kerning

```as
public function kerning(first:int, second:int):int
```

How much closer (negative) or farther the second glyph goes after the first, in font units.

#### TrueType.scaleForEm

```as
public function scaleForEm(pixels:Number):Number
```

The scale (pixels per font unit) that makes an em `pixels` high.

#### TrueType.bake

```as
public function bake(size:Number, first:int = 32, last:int = 126, extraLineGap:int = 0):Font
```

Draws the characters from `first` to `last` at a pixel size into a `Font`, in an atlas of white pixels whose alpha is
the coverage. `size` is the height of an em; `extraLineGap` pixels are added between lines.
Characters the font does not have are left out.

#### constructor TrueType

```as
public function TrueType()
```

