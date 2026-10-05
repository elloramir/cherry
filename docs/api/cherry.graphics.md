---
title: cherry.graphics
parent: API Reference
nav_order: 6
---

# package `cherry.graphics`

| Name | Kind | Summary |
|---|---|---|
| [Color](#color) | class | RGBA color with components from 0 to 1. |
| [Draw](#draw) | class | Immediate-mode 2D (and a little 3D) drawing on top of GPU. |
| [Texture](#texture) | class | Image stored on the GPU. |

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

#### Color.set

```as
public function set(r:Number, g:Number, b:Number, a:Number = 1):Color
```

Sets the components and returns this color.

#### Color.apply

```as
public function apply():void
```

Makes it the current drawing color.

## Draw

```as
public class Draw
```

Immediate-mode 2D (and a little 3D) drawing on top of GPU. Call GPU.draw() at the end of the frame to flush.

### Methods

#### Draw.texture

```as
public static function texture(tex:Texture, x:Number, y:Number, scale:Number = 1):void
```

Draws `tex` with its top-left corner at (x, y), scaled by `scale`.

#### Draw.textureRegion

```as
public static function textureRegion(tex:Texture, sx:Number, sy:Number, sw:Number, sh:Number, x:Number, y:Number, scale:Number = 1):void
```

Draws the part (sx, sy, sw, sh) of `tex` at (x, y), scaled by `scale`.

#### Draw.rect

```as
public static function rect(x:Number, y:Number, w:Number, h:Number):void
```

Filled rectangle in the current color.

#### Draw.rectLines

```as
public static function rectLines(x:Number, y:Number, w:Number, h:Number):void
```

Rectangle outline in the current color.

#### Draw.line

```as
public static function line(x1:Number, y1:Number, x2:Number, y2:Number):void
```

Line segment in the current color.

#### Draw.triangle

```as
public static function triangle(x1:Number, y1:Number, x2:Number, y2:Number, x3:Number, y3:Number):void
```

Filled triangle in the current color.

#### Draw.circle

```as
public static function circle(cx:Number, cy:Number, radius:Number, segments:int = 24):void
```

Filled circle approximated by `segments` triangles.

#### Draw.quad

```as
public static function quad():void
```

Unit quad (0,0)-(1,1) with texture coordinates; position it with the GPU matrix.

#### Draw.cube

```as
public static function cube():void
```

Unit cube centered on the origin, with normals; position it with the GPU matrix.

#### constructor Draw

```as
public function Draw()
```

## Texture

```as
public class Texture
```

Image stored on the GPU.

### Properties

| Member | Description |
|---|---|
| `public var id:int` | GPU handle of the texture. |
| `public var width:int` | Width in pixels. |
| `public var height:int` | Height in pixels. |

### Methods

#### constructor Texture

```as
public function Texture(pixels:int, width:int, height:int)
```

Uploads RGBA pixels (`pixels` is a pointer into linear memory).

#### Texture.dispose

```as
public function dispose():void
```

Frees the GPU texture.

