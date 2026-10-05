---
title: cherry.gpu
parent: API Reference
nav_order: 5
---

# package `cherry.gpu`

| Name | Kind | Summary |
|---|---|---|
| [GPU](#gpu) | class | Thin layer over the renderer: immediate-mode vertices, matrices, textures and state. |

## GPU

```as
public class GPU
```

Thin layer over the renderer: immediate-mode vertices, matrices, textures and state. Prefer Draw for common shapes.

### Properties

| Member | Description |
|---|---|
| `public static const POINTS:int = 0` | Primitive mode: points. |
| `public static const LINES:int = 1` | Primitive mode: lines (2 vertices each). |
| `public static const TRIANGLES:int = 2` | Primitive mode: triangles (3 vertices each). |
| `public static const QUADS:int = 3` | Primitive mode: quads (4 vertices each). |
| `public static const MODELVIEW:int = 0` | Matrix stack: model-view. |
| `public static const PROJECTION:int = 1` | Matrix stack: projection. |
| `public static const TEXTURE_MATRIX:int = 2` | Matrix stack: texture. |

### Methods

#### GPU.begin

```as
public static native function begin(mode:int):void
```

Starts a primitive; follow with vertex calls and end().

#### GPU.end

```as
public static native function end():void
```

Ends the current primitive.

#### GPU.vertex2f

```as
public static native function vertex2f(x:Number, y:Number):void
```

Adds a 2D vertex.

#### GPU.vertex3f

```as
public static native function vertex3f(x:Number, y:Number, z:Number):void
```

Adds a 3D vertex.

#### GPU.color3f

```as
public static native function color3f(r:Number, g:Number, b:Number):void
```

Sets the current color (opaque).

#### GPU.color4f

```as
public static native function color4f(r:Number, g:Number, b:Number, a:Number):void
```

Sets the current color.

#### GPU.color4ub

```as
public static native function color4ub(r:int, g:int, b:int, a:int):void
```

Sets the current color from 0-255 components.

#### GPU.texCoord2f

```as
public static native function texCoord2f(x:Number, y:Number):void
```

Sets the current texture coordinate.

#### GPU.normal3f

```as
public static native function normal3f(x:Number, y:Number, z:Number):void
```

Sets the current normal.

#### GPU.matrixMode

```as
public static native function matrixMode(mode:int):void
```

Selects the matrix stack (MODELVIEW, PROJECTION, TEXTURE_MATRIX).

#### GPU.loadIdentity

```as
public static native function loadIdentity():void
```

Resets the current matrix.

#### GPU.pushMatrix

```as
public static native function pushMatrix():void
```

Saves the current matrix.

#### GPU.popMatrix

```as
public static native function popMatrix():void
```

Restores the saved matrix.

#### GPU.translatef

```as
public static native function translatef(x:Number, y:Number, z:Number):void
```

Multiplies the current matrix by a translation.

#### GPU.rotatef

```as
public static native function rotatef(angle:Number, x:Number, y:Number, z:Number):void
```

Multiplies the current matrix by a rotation of `angle` degrees around (x, y, z).

#### GPU.scalef

```as
public static native function scalef(x:Number, y:Number, z:Number):void
```

Multiplies the current matrix by a scale.

#### GPU.ortho

```as
public static native function ortho(left:Number, right:Number, bottom:Number, top:Number, near:Number, far:Number):void
```

Orthographic projection.

#### GPU.perspective

```as
public static native function perspective(fovY:Number, aspect:Number, near:Number, far:Number):void
```

Perspective projection (`fovY` in radians).

#### GPU.frustum

```as
public static native function frustum(left:Number, right:Number, bottom:Number, top:Number, near:Number, far:Number):void
```

Perspective projection from a frustum.

#### GPU.viewport

```as
public static native function viewport(x:int, y:int, w:int, h:int):void
```

Sets the viewport rectangle in pixels.

#### GPU.scissor

```as
public static native function scissor(x:int, y:int, w:int, h:int):void
```

Sets the scissor rectangle in pixels.

#### GPU.setTexture

```as
public static native function setTexture(id:int):void
```

Binds a texture (0 for none).

#### GPU.disableTexture

```as
public static native function disableTexture():void
```

Stops texturing.

#### GPU.loadTexture

```as
public static native function loadTexture(ptr:int, width:int, height:int):int
```

Uploads RGBA pixels and returns the texture id.

#### GPU.updateTexture

```as
public static native function updateTexture(id:int, ptr:int, width:int, height:int):void
```

Replaces the pixels of a texture.

#### GPU.unloadTexture

```as
public static native function unloadTexture(id:int):void
```

Frees a texture.

#### GPU.enableDepthTest

```as
public static native function enableDepthTest():void
```

Turns the depth test on.

#### GPU.disableDepthTest

```as
public static native function disableDepthTest():void
```

Turns the depth test off.

#### GPU.setBlendMode

```as
public static native function setBlendMode(mode:int):void
```

Selects the blend mode.

#### GPU.clearColor

```as
public static native function clearColor(r:Number, g:Number, b:Number, a:Number):void
```

Sets the color used by clear().

#### GPU.clear

```as
public static native function clear():void
```

Clears the frame with the clear color.

#### GPU.draw

```as
public static native function draw():void
```

Flushes everything drawn so far to the screen.

#### constructor GPU

```as
public function GPU()
```

