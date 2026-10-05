---
title: cherry.graphics.gpu
parent: API Reference
nav_order: 7
---

# package `cherry.graphics.gpu`

| Name | Kind | Summary |
|---|---|---|
| [GPU](#gpu) | class | The graphics device of an open window: immediate-mode vertices, matrices and render state. |
| [RenderTarget](#rendertarget) | class | A blank texture to draw into: `gpu.setTarget(target)`, draw, `gpu.setTarget(null)`, then draw the target like any texture. |
| [Shader](#shader) | class | A fragment shader written in GLSL as a function `vec4 effect(vec4 color, sampler2D tex, vec2 uv)`: `color` is the vertex color, `tex` the bound texture (white when there is none) and `uv` the texture coordinate; the result is the color of the pixel. |
| [Texture](#texture) | class | Image stored on the GPU. |

## GPU

```as
public class GPU
```

The graphics device of an open window: immediate-mode vertices, matrices and render state.
Create it once the window is open (in `onInit`) and hand it to whatever draws:
`new Renderer2D(gpu)`, `new Texture(gpu, ...)`, `new Shader(gpu, ...)`.
The render state (blend mode, depth test, shader, color, matrices) starts every frame at its defaults.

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
| `public static const BLEND_NONE:int = 0` | Blend mode: the source replaces the destination. |
| `public static const BLEND_ALPHA:int = 1` | Blend mode: the source is mixed in by its alpha (the default). |
| `public static const BLEND_ADD:int = 2` | Blend mode: the source, scaled by its alpha, is added to the destination. |
| `public static const BLEND_MULTIPLY:int = 3` | Blend mode: the source is multiplied with the destination. |

### Methods

#### constructor GPU

```as
public function GPU(window:Window)
```

Throws an Error when `window` is not open yet.

#### GPU.window

```as
public function get window():Window
```

The window this device draws to.

#### GPU.clear

```as
public native function clear(r:Number, g:Number, b:Number, a:Number):void
```

Clears the frame (and the depth buffer) with a color, discarding what was drawn before.

#### GPU.begin

```as
public native function begin(mode:int):void
```

Starts a primitive; follow with vertex calls and end().

#### GPU.end

```as
public native function end():void
```

Ends the current primitive.

#### GPU.vertex2f

```as
public native function vertex2f(x:Number, y:Number):void
```

Adds a 2D vertex.

#### GPU.vertex3f

```as
public native function vertex3f(x:Number, y:Number, z:Number):void
```

Adds a 3D vertex.

#### GPU.color3f

```as
public native function color3f(r:Number, g:Number, b:Number):void
```

Sets the current color (opaque).

#### GPU.color4f

```as
public native function color4f(r:Number, g:Number, b:Number, a:Number):void
```

Sets the current color.

#### GPU.color4ub

```as
public native function color4ub(r:int, g:int, b:int, a:int):void
```

Sets the current color from 0-255 components.

#### GPU.texCoord2f

```as
public native function texCoord2f(x:Number, y:Number):void
```

Sets the current texture coordinate.

#### GPU.matrixMode

```as
public native function matrixMode(mode:int):void
```

Selects the matrix stack (MODELVIEW, PROJECTION, TEXTURE_MATRIX).

#### GPU.loadIdentity

```as
public native function loadIdentity():void
```

Resets the current matrix.

#### GPU.pushMatrix

```as
public native function pushMatrix():void
```

Saves the current matrix.

#### GPU.popMatrix

```as
public native function popMatrix():void
```

Restores the saved matrix.

#### GPU.translatef

```as
public native function translatef(x:Number, y:Number, z:Number):void
```

Multiplies the current matrix by a translation.

#### GPU.rotatef

```as
public native function rotatef(angle:Number, x:Number, y:Number, z:Number):void
```

Multiplies the current matrix by a rotation of `angle` degrees around (x, y, z).

#### GPU.scalef

```as
public native function scalef(x:Number, y:Number, z:Number):void
```

Multiplies the current matrix by a scale.

#### GPU.ortho

```as
public native function ortho(left:Number, right:Number, bottom:Number, top:Number, near:Number, far:Number):void
```

Orthographic projection.

#### GPU.perspective

```as
public native function perspective(fovY:Number, aspect:Number, near:Number, far:Number):void
```

Perspective projection (`fovY` in radians).

#### GPU.frustum

```as
public native function frustum(left:Number, right:Number, bottom:Number, top:Number, near:Number, far:Number):void
```

Perspective projection from a frustum.

#### GPU.viewport

```as
public native function viewport(x:int, y:int, w:int, h:int):void
```

Sets the viewport rectangle in pixels (origin at the top-left).

#### GPU.scissor

```as
public native function scissor(x:int, y:int, w:int, h:int):void
```

Sets the scissor rectangle in pixels (origin at the top-left).

#### GPU.target

```as
public function get target():Texture
```

The texture being drawn into, or null for the window.

#### GPU.setTarget

```as
public function setTarget(texture:Texture):void
```

Draws the following primitives into `texture` (a `RenderTarget`, or a `Texture` made with 0 pixels); null goes back to the window.
Each target keeps its own matrices and render state, which start at their defaults every time it is selected, and
what it shows to the window is what it held when it was last deselected.

#### GPU.setTexture

```as
public function setTexture(texture:Texture):void
```

Textures the following primitives with `texture`; null draws untextured.

#### GPU.setShader

```as
public function setShader(shader:Shader):void
```

Runs the following primitives through `shader`; null goes back to the default one.

#### GPU.setBlend

```as
public function setBlend(mode:int):void
```

Selects how the following primitives are mixed into the frame (BLEND_*).

#### GPU.setDepthTest

```as
public function setDepthTest(on:Boolean):void
```

Turns the depth test on or off.

## RenderTarget

```as
public class RenderTarget extends Texture
```

A blank texture to draw into: `gpu.setTarget(target)`, draw, `gpu.setTarget(null)`, then draw the target like any texture.

### Methods

#### constructor RenderTarget

```as
public function RenderTarget(gpu:GPU, width:int, height:int, smooth:Boolean = false)
```

## Shader

```as
public class Shader
```

A fragment shader written in GLSL as a function `vec4 effect(vec4 color, sampler2D tex, vec2 uv)`:
`color` is the vertex color, `tex` the bound texture (white when there is none) and `uv` the texture coordinate;
the result is the color of the pixel. Select it with `GPU.setShader`.

`vec4 effect(vec4 color, sampler2D tex, vec2 uv) { float g = dot(texture(tex, uv).rgb, vec3(0.3, 0.6, 0.1)); return vec4(g, g, g, 1.0) * color; }`

### Methods

#### constructor Shader

```as
public function Shader(gpu:GPU, effect:String)
```

Compiles `effect`; throws an Error (and the driver log goes to the error output) when it does not compile.

#### Shader.dispose

```as
public function dispose():void
```

Frees the shader.

## Texture

```as
public class Texture
```

Image stored on the GPU.

### Properties

| Member | Description |
|---|---|
| `public var flipped:Boolean` | True when the image is stored upside down (a render target on some backends): sample it with the v coordinate inverted. |
| `public var width:int` | Width in pixels. |
| `public var height:int` | Height in pixels. |

### Methods

#### constructor Texture

```as
public function Texture(gpu:GPU, pixels:int, width:int, height:int, smooth:Boolean = false)
```

Uploads RGBA pixels (`pixels` is a pointer into linear memory). With 0 instead of pixels it is blank and can be drawn into,
see `GPU.setTarget`. Sampling is nearest unless `smooth`.

#### Texture.dispose

```as
public function dispose():void
```

Frees the GPU texture.

