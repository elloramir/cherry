---
title: cherry.graphics.image
parent: API Reference
nav_order: 7
---

# package `cherry.graphics.image`

| Name | Kind | Summary |
|---|---|---|
| [Bmp](#bmp) | class | Decodes a BMP file into an RGBA Image. |
| [Image](#image) | class | A picture in memory: `width` x `height` pixels as RGBA bytes (`data`). |
| [Jpeg](#jpeg) | class | Reads JPEG pictures. |
| [Png](#png) | class |  |
| [Qoi](#qoi) | class | QOI encoder and decoder (Quite OK Image format). |
| [Tga](#tga) | class | Reads and writes Targa (.tga) pictures. |

## Bmp

```as
public class Bmp
```

Decodes a BMP file into an RGBA Image. Throws an Error that says what is wrong or unsupported.

### Methods

#### Bmp.decode

```as
public static function decode(src:ByteArray):Image
```

#### Bmp.encode

```as
public static function encode(image:Image):ByteArray
```

#### constructor Bmp

```as
public function Bmp()
```

## Image

```as
public class Image
```

A picture in memory: `width` x `height` pixels as RGBA bytes (`data`). Nothing here touches the GPU; make a
texture with `new Texture(...)` from `data.pointer` to draw it.

<pre>
var image:Image = Image.load("hero.png");
var texture:Texture = new Texture(image.data.pointer, image.width, image.height);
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

Reads an image file; the format is found from the bytes, see `decode`.

#### Image.save

```as
public function save(path:String):void
```

Writes the image to `path`; the format comes from the extension, see `encode`.

#### Image.blit

```as
public function blit(src:Image, sx:int, sy:int, w:int, h:int, dx:int, dy:int):void
```

Copies the rectangle (`sx`, `sy`, `w`, `h`) of `src` to (`dx`, `dy`), pixels and all, without blending. What falls outside
either image is left out.

#### Image.opaqueBounds

```as
public function opaqueBounds():Rect
```

The smallest rectangle that holds every pixel that is not fully transparent, or null when there is none.

#### Image.dispose

```as
public function dispose():void
```

Frees the pixels.

#### Image.decode

```as
public static function decode(src:ByteArray):Image
```

Decodes PNG, JPEG, QOI, BMP or TGA data (JPEG: baseline only), told apart by their first bytes (TGA has no signature, so it is what
remains). Throws an Error that says what is wrong or unsupported.

#### Image.encode

```as
public function encode(format:String):ByteArray
```

The file bytes of the image in `format`: "png", "qoi", "bmp" or "tga" (any case).

## Jpeg

```as
public class Jpeg
```

Reads JPEG pictures.

### Methods

#### Jpeg.decode

```as
public static function decode(src:ByteArray):Image
```

Decodes a baseline or extended sequential JPEG: Huffman coded, 8 bits, gray or YCbCr, any chroma subsampling,
restart intervals. Chroma is upsampled like libjpeg does (triangle filter for 2x, replication otherwise). Throws an Error that says what is wrong or unsupported.

#### constructor Jpeg

```as
public function Jpeg()
```

## Png

```as
public class Png
```

### Methods

#### Png.decode

```as
public static function decode(src:ByteArray):Image
```

#### Png.encode

```as
public static function encode(image:Image):ByteArray
```

#### constructor Png

```as
public function Png()
```

## Qoi

```as
public class Qoi
```

QOI encoder and decoder (Quite OK Image format).

### Methods

#### Qoi.decode

```as
public static function decode(src:ByteArray):Image
```

Decodes a QOI file (3 or 4 channels, any size) into an RGBA Image. Throws an Error that says what is wrong.

#### Qoi.encode

```as
public static function encode(image:Image):ByteArray
```

The QOI file of `image` (4 channels, sRGB with linear alpha).

#### constructor Qoi

```as
public function Qoi()
```

## Tga

```as
public class Tga
```

Reads and writes Targa (.tga) pictures.

### Methods

#### Tga.decode

```as
public static function decode(src:ByteArray):Image
```

Decodes a TGA file: color-mapped, true color or gray, raw or run-length encoded, 8 to 32 bits per pixel, any origin.
Throws an Error that says what is wrong or unsupported.

#### Tga.encode

```as
public static function encode(image:Image):ByteArray
```

The TGA file of `image`: uncompressed, 32 bits per pixel with alpha, origin at the top left.

#### constructor Tga

```as
public function Tga()
```

