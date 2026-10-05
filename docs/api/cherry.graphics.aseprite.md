---
title: cherry.graphics.aseprite
parent: API Reference
nav_order: 7
---

# package `cherry.graphics.aseprite`

| Name | Kind | Summary |
|---|---|---|
| [AseCel](#asecel) | class | The image a layer has in one frame. |
| [AseFrame](#aseframe) | class | One frame of the animation. |
| [AseLayer](#aselayer) | class | A layer of an Aseprite file (an image layer, a group or a tilemap). |
| [AseSheet](#asesheet) | class | Frames of a sprite packed on one RGBA image. |
| [AseSlice](#aseslice) | class | A named rectangle of the sprite. |
| [AseSliceKey](#aseslicekey) | class | The bounds, nine-patch center and pivot of a slice in one frame. |
| [AseTag](#asetag) | class | A named range of frames. |
| [AseTileset](#asetileset) | class | A set of tiles used by tilemap layers. |
| [Aseprite](#aseprite) | class | Reader and renderer for Aseprite files (.ase / .aseprite). |

## AseCel

```as
public class AseCel
```

The image a layer has in one frame.

### Properties

| Member | Description |
|---|---|
| `public static const RAW:int = 0` | Cel types. |
| `public static const LINKED:int = 1` |  |
| `public static const COMPRESSED:int = 2` |  |
| `public static const TILEMAP:int = 3` |  |
| `public var layer:int` | Index of the layer. |
| `public var x:int` | Position of the image inside the sprite. |
| `public var y:int` |  |
| `public var opacity:int = 255` | 0 to 255. |
| `public var type:int` |  |
| `public var zIndex:int` | Drawing order inside the same layer: cels sort by layer index plus z-index. |
| `public var width:int` | Size of the image in pixels (in tiles for a tilemap). |
| `public var height:int` |  |
| `public var linkedFrame:int = -1` | For a linked cel, the frame whose cel of the same layer is shown. |
| `public var data:ByteArray` | The pixels as stored in the file (color depth of the sprite), or the 32 bit tile numbers of a tilemap. |
| `public var tileMask:uint = 536870911` | Tilemap: mask of the tile id inside each 32 bit entry and the flip flags. |
| `public var flipXMask:uint = 536870912` |  |
| `public var flipYMask:uint = 1073741824` |  |
| `public var flipDiagonalMask:uint = 2147483648` |  |
| `public var rgba:ByteArray` | The pixels converted to RGBA (filled on demand). |
| `public var userData:String = ""` |  |
| `public var userColor:uint` |  |

### Methods

#### constructor AseCel

```as
public function AseCel()
```

## AseFrame

```as
public class AseFrame
```

One frame of the animation.

### Properties

| Member | Description |
|---|---|
| `public var duration:int` | How long the frame is shown, in milliseconds. |
| `public var cels:Array = ...` | The cels of the frame, in file order. |

### Methods

#### constructor AseFrame

```as
public function AseFrame(duration:int = 100)
```

#### AseFrame.celOf

```as
public function celOf(layer:int):AseCel
```

The cel of a layer, or null when the layer has none in this frame.

## AseLayer

```as
public class AseLayer
```

A layer of an Aseprite file (an image layer, a group or a tilemap).

### Properties

| Member | Description |
|---|---|
| `public static const NORMAL:int = 0` |  |
| `public static const MULTIPLY:int = 1` |  |
| `public static const SCREEN:int = 2` |  |
| `public static const OVERLAY:int = 3` |  |
| `public static const DARKEN:int = 4` |  |
| `public static const LIGHTEN:int = 5` |  |
| `public static const COLOR_DODGE:int = 6` |  |
| `public static const COLOR_BURN:int = 7` |  |
| `public static const HARD_LIGHT:int = 8` |  |
| `public static const SOFT_LIGHT:int = 9` |  |
| `public static const DIFFERENCE:int = 10` |  |
| `public static const EXCLUSION:int = 11` |  |
| `public static const HUE:int = 12` |  |
| `public static const SATURATION:int = 13` |  |
| `public static const COLOR:int = 14` |  |
| `public static const LUMINOSITY:int = 15` |  |
| `public static const ADDITION:int = 16` |  |
| `public static const SUBTRACT:int = 17` |  |
| `public static const DIVIDE:int = 18` |  |
| `public static const IMAGE:int = 0` | Layer types. |
| `public static const GROUP:int = 1` |  |
| `public static const TILEMAP:int = 2` |  |
| `public var name:String = ""` |  |
| `public var flags:int` | Bit flags: 1 visible, 2 editable, 4 movement locked, 8 background, 16 prefer linked cels, 32 collapsed, 64 reference. |
| `public var type:int` | IMAGE, GROUP or TILEMAP. |
| `public var level:int` | Nesting depth: 0 for layers at the top, the group's level plus one inside a group. |
| `public var blend:int` | One of the blend mode constants. |
| `public var opacity:int = 255` | 0 to 255. |
| `public var tileset:int = -1` | Index of the tileset for a tilemap layer. |
| `public var userData:String = ""` |  |
| `public var userColor:uint` |  |

### Methods

#### AseLayer.visible

```as
public function get visible():Boolean
```

#### AseLayer.background

```as
public function get background():Boolean
```

#### AseLayer.isGroup

```as
public function get isGroup():Boolean
```

#### AseLayer.isTilemap

```as
public function get isTilemap():Boolean
```

#### constructor AseLayer

```as
public function AseLayer()
```

## AseSheet

```as
public class AseSheet
```

Frames of a sprite packed on one RGBA image.

### Properties

| Member | Description |
|---|---|
| `public var width:int` |  |
| `public var height:int` |  |
| `public var pixels:ByteArray = ...` | RGBA pixels, width x height x 4. |
| `public var rects:Array = ...` | One [x, y, width, height] per frame. |

### Methods

#### constructor AseSheet

```as
public function AseSheet(width:int, height:int)
```

#### AseSheet.put

```as
public function put(src:ByteArray, w:int, h:int, x:int, y:int):void
```

Copies a w x h RGBA image to (x, y).

#### AseSheet.texture

```as
public function texture():Texture
```

Uploads the sheet to the GPU.

## AseSlice

```as
public class AseSlice
```

A named rectangle of the sprite.

### Properties

| Member | Description |
|---|---|
| `public var name:String = ""` |  |
| `public var keys:Array = ...` | The keys, in frame order. |
| `public var userData:String = ""` |  |
| `public var userColor:uint` |  |

### Methods

#### AseSlice.keyAt

```as
public function keyAt(frame:int):AseSliceKey
```

The key in force at `frame`: the last one that starts at or before it.

#### constructor AseSlice

```as
public function AseSlice()
```

## AseSliceKey

```as
public class AseSliceKey
```

The bounds, nine-patch center and pivot of a slice in one frame.

### Properties

| Member | Description |
|---|---|
| `public var frame:int` | The first frame this key applies to. |
| `public var x:int` |  |
| `public var y:int` |  |
| `public var width:int` |  |
| `public var height:int` |  |
| `public var center:Array` | Nine-patch center, relative to the slice; null when the slice is not a nine-patch. |
| `public var pivot:Array` | Pivot, relative to the slice; null when the slice has none. |

### Methods

#### constructor AseSliceKey

```as
public function AseSliceKey()
```

## AseTag

```as
public class AseTag
```

A named range of frames.

### Properties

| Member | Description |
|---|---|
| `public static const FORWARD:int = 0` | Directions. |
| `public static const REVERSE:int = 1` |  |
| `public static const PING_PONG:int = 2` |  |
| `public static const PING_PONG_REVERSE:int = 3` |  |
| `public var name:String = ""` |  |
| `public var from:int` | First and last frame, inclusive. |
| `public var to:int` |  |
| `public var direction:int` |  |
| `public var repeat:int` | How many times the range plays; 0 means forever. |
| `public var color:uint` | Color of the tag in the editor, 0xRRGGBB. |
| `public var userData:String = ""` |  |

### Methods

#### AseTag.length

```as
public function get length():int
```

Number of frames in the range.

#### constructor AseTag

```as
public function AseTag()
```

## AseTileset

```as
public class AseTileset
```

A set of tiles used by tilemap layers.

### Properties

| Member | Description |
|---|---|
| `public var id:int` |  |
| `public var name:String = ""` |  |
| `public var tileCount:int` |  |
| `public var tileWidth:int` |  |
| `public var tileHeight:int` |  |
| `public var baseIndex:int = 1` | Number shown for the first tile in the editor. |
| `public var emptyFirst:Boolean` | Whether tile 0 means "empty". |
| `public var data:ByteArray` | The tiles stacked vertically, in the color depth of the sprite. |
| `public var rgba:ByteArray` | The tiles as RGBA (filled on demand). |

### Methods

#### constructor AseTileset

```as
public function AseTileset()
```

## Aseprite

```as
public class Aseprite
```

Reader and renderer for Aseprite files (.ase / .aseprite). Layers, cels (raw, linked, compressed and
tilemap), tags, slices, tilesets and palettes are parsed; frames are composited to RGBA with the blend
modes of the layers.

<pre>
var ase:Aseprite = Aseprite.load("hero.aseprite");
var idle:AseTag = ase.tag("idle");
var pixels:ByteArray = ase.renderFrame(idle.from);
</pre>

### Properties

| Member | Description |
|---|---|
| `public var width:int` | Size of the sprite in pixels. |
| `public var height:int` |  |
| `public var colorDepth:int` | 32 (RGBA), 16 (grayscale) or 8 (indexed). |
| `public var frames:Array = ...` |  |
| `public var layers:Array = ...` |  |
| `public var tags:Array = ...` |  |
| `public var slices:Array = ...` |  |
| `public var tilesets:Array = ...` |  |
| `public var palette:ByteArray = ...` | The palette as RGBA bytes, four per entry. |
| `public var transparentIndex:int` | For indexed sprites: the palette entry that is transparent. |
| `public var pixelWidth:int = 1` | Size of a pixel (width over height) for sprites with non square pixels. |
| `public var pixelHeight:int = 1` |  |
| `public var layerOpacityValid:Boolean` | Whether the layers' own opacity counts (a flag of the file header). |
| `public var speed:int` | Default delay of a frame, in milliseconds (deprecated header field). |

### Methods

#### Aseprite.load

```as
public static function load(path:String):Aseprite
```

Reads and parses a file.

#### Aseprite.parse

```as
public static function parse(bytes:ByteArray):Aseprite
```

Parses the contents of a file; the byte array may be at any position and is left at the end of the data.

#### Aseprite.tag

```as
public function tag(name:String):AseTag
```

The tag called `name`, or null.

#### Aseprite.layer

```as
public function layer(name:String):AseLayer
```

The layer called `name`, or null.

#### Aseprite.layerIndex

```as
public function layerIndex(name:String):int
```

The index of the layer called `name`, or -1.

#### Aseprite.slice

```as
public function slice(name:String):AseSlice
```

The slice called `name`, or null.

#### Aseprite.tileset

```as
public function tileset(id:int):AseTileset
```

The tileset with this id, or null.

#### Aseprite.layerVisible

```as
public function layerVisible(index:int):Boolean
```

Whether the layer and all the groups above it are visible.

#### Aseprite.sequence

```as
public function sequence(t:AseTag):Array
```

The frame numbers a tag plays through once, following its direction (ping-pong goes there and back).

#### Aseprite.duration

```as
public function duration(from:int = 0, to:int = -1):int
```

Total duration of the frames from `from` to `to`, in milliseconds.

#### Aseprite.celPixels

```as
public function celPixels(cel:AseCel):ByteArray
```

The cel's pixels as RGBA (width x height x 4 bytes); tilemaps are expanded to pixels.

#### Aseprite.celWidth

```as
public function celWidth(cel:AseCel):int
```

Width of the pixel image of a cel (tilemap cels are measured in tiles).

#### Aseprite.celHeight

```as
public function celHeight(cel:AseCel):int
```

#### Aseprite.renderFrame

```as
public function renderFrame(index:int, includeHidden:Boolean = false, only:Function = null):ByteArray
```

The frame composited to RGBA (straight alpha, width x height x 4 bytes). Hidden layers are skipped
unless `includeHidden`; `only` (optional) is called with each layer and decides whether it is drawn.

#### Aseprite.texture

```as
public function texture(index:int, includeHidden:Boolean = false):Texture
```

The frame as a texture.

#### Aseprite.sheet

```as
public function sheet(columns:int = 0, padding:int = 0):AseSheet
```

All the frames laid out on one image, `columns` frames per row (about square by default).

#### constructor Aseprite

```as
public function Aseprite()
```

