---
title: cherry.graphics.packer
parent: API Reference
nav_order: 8
---

# package `cherry.graphics.packer`

| Name | Kind | Summary |
|---|---|---|
| [Atlas](#atlas) | class | Collects images by name, packs them into one texture and hands back, for each, the part of the texture it is in (`source`) and its `frame`. |
| [Packer](#packer) | class | Packs rectangles into a bin with the MaxRects algorithm (best short side fit). |
| [PackerItem](#packeritem) | class | A rectangle handed to a Packer, and where it ended up. |

## Atlas

```as
public class Atlas
```

Collects images by name, packs them into one texture and hands back, for each, the part of the texture it is in (`source`) and
its `frame`. The empty margin of every image is cut off before packing and kept in the frame, so `Batcher.imageEx` still draws
an image where the whole one would.

<pre>
var atlas:Atlas = new Atlas();
atlas.add("hero/0", heroFrame0);
atlas.add("tiles/3x1", tiles, new Rect(24, 8, 8, 8));
atlas.pack();
batcher.imageEx(atlas.texture, atlas.source("hero/0"), atlas.frame("hero/0"), x, y);
</pre>

### Properties

| Member | Description |
|---|---|
| `public var padding:int = 1` | Empty pixels kept around every image in the texture, so that sampling never reaches a neighbour. |
| `public var trim:Boolean = true` | Cut the transparent margin off the images. |

### Methods

#### Atlas.add

```as
public function add(name:String, image:Image, region:Rect = null):void
```

Adds an image, or the part `region` of it, under a name. Throws an Error for a name used before or after `pack`.

#### Atlas.pack

```as
public function pack(smooth:Boolean = false):void
```

Packs the images into a texture (nearest sampling unless `smooth`). Throws an Error when they do not fit.

#### Atlas.texture

```as
public function get texture():Texture
```

The texture that holds the images; null before `pack`.

#### Atlas.has

```as
public function has(name:String):Boolean
```

True when there is an image with this name.

#### Atlas.source

```as
public function source(name:String):Rect
```

The part of the texture an image is in, or null when there is none with this name.

#### Atlas.frame

```as
public function frame(name:String):Rect
```

The untrimmed bounds of an image (see `Batcher.imageEx`), or null when there is none with this name.

#### Atlas.dispose

```as
public function dispose():void
```

Frees the texture.

#### constructor Atlas

```as
public function Atlas()
```

## Packer

```as
public class Packer
```

Packs rectangles into a bin with the MaxRects algorithm (best short side fit). It only deals with
positions and sizes: build a sprite sheet by copying each image to the position of its item.

<pre>
var packer:Packer = new Packer();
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

#### Packer.add

```as
public function add(width:int, height:int, tag:* = null):PackerItem
```

Adds a rectangle to pack; the returned item is filled in by pack().

#### Packer.clear

```as
public function clear():void
```

Forgets every rectangle.

#### Packer.find

```as
public function find(tag:*):PackerItem
```

The item added with this tag, or null.

#### Packer.unplaced

```as
public function get unplaced():Array
```

The rectangles that did not fit.

#### Packer.occupancy

```as
public function get occupancy():Number
```

Share of the bin covered by rectangles, 0 to 1.

#### Packer.pack

```as
public function pack():Boolean
```

Places every rectangle in the smallest bin it can find, growing from a size that matches the total area
up to maxWidth x maxHeight. Returns true when everything fit; otherwise the rectangles that did not are in
`unplaced` and the others are placed in the largest bin.

#### Packer.packInto

```as
public function packInto(binWidth:int, binHeight:int):Boolean
```

Places the rectangles in a bin of exactly this size (nothing grows); true when everything fit.

#### constructor Packer

```as
public function Packer()
```

## PackerItem

```as
public class PackerItem
```

A rectangle handed to a Packer, and where it ended up.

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

#### constructor PackerItem

```as
public function PackerItem(width:int, height:int, tag:* = null)
```

#### PackerItem.right

```as
public function get right():int
```

Right edge (exclusive).

#### PackerItem.bottom

```as
public function get bottom():int
```

Bottom edge (exclusive).

