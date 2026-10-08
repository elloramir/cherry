---
title: cherry.graphics
parent: API Reference
nav_order: 4
---

# package `cherry.graphics`

| Name | Kind | Summary |
|---|---|---|
| [Batcher](#batcher) | class | Records what is drawn in a frame, and draws it all at once: 2D drawing in pixel coordinates, the origin at the top-left corner and y growing downward. |
| [Color](#color) | class | RGBA color with components from 0 to 1. |
| [FrameBuffer](#framebuffer) | class | A place to draw to that is not the window: a texture with a framebuffer behind it, and a depth buffer when asked. |
| [OpenGL](#opengl) | class | OpenGL ES 3, as the program gets it: the constants, and every function the runtime loads as a static method with the name it has in C without the `gl` (`OpenGL.clear(OpenGL.COLOR_BUFFER_BIT)`). |
| [Shader](#shader) | class | A program of the graphics card: the GLSL ES 3.00 source of its two stages, built the first time it is used (so one can be made before the window exists). |
| [Texture](#texture) | class | An image in video memory: the name OpenGL gave it and its size. |

## Batcher

```as
public class Batcher
```

Records what is drawn in a frame, and draws it all at once: 2D drawing in pixel coordinates, the origin at the top-left corner
and y growing downward. Nothing is sent to the graphics device while recording, so the order of the calls is the order of
drawing, and the state (blend mode, scissor, shader, mode, transform) only cuts the vertices into batches of the same state.
A change of texture cuts them too, except for what needs none (shapes), which joins whichever batch is open.

`clear()` forgets what was recorded, and `render()` draws it into a frame buffer or the window, as often as wanted, with other projections.

<pre>
batcher.clear();
batcher.setColor(Color.hex(0xffcc00));
batcher.roundRect(20, 20, 200, 60, 12);
batcher.setColor(new Color(1, 1, 1));
batcher.print(Font.standard(), "hello", 36, 36);
FrameBuffer.clear(Color.hex(0x202030));
batcher.render();
</pre>

Every vertex says how its texture is used (a `Mode`): `NORMAL` multiplies it with the color, `WASH` takes only its alpha
and `FILL` ignores it, which is what the shapes do. Textures and shaders are the ones of `Texture` and `Shader`: one destroyed
while the batcher holds what refers to it makes `render` fail, so `clear()` first.

### Properties

| Member | Description |
|---|---|
| `public static const NORMAL:int = 0` | Mode: the texture multiplied by the color (images and text). |
| `public static const WASH:int = 1` | Mode: the color, with the alpha of the texture. |
| `public static const FILL:int = 2` | Mode: the color alone. |
| `public static const BLEND_NONE:int = 0` | Blend mode : the source replaces the destination. |
| `public static const BLEND_ALPHA:int = 1` | Blend mode: the source is mixed in by its alpha (the default). |
| `public static const BLEND_PREMULTIPLIED:int = 2` | Blend mode: like `BLEND_ALPHA` for a source whose color is already multiplied by its alpha. |
| `public static const BLEND_ADD:int = 3` | Blend mode: the source, scaled by its alpha, is added to the destination. |
| `public static const BLEND_SUBTRACT:int = 4` | Blend mode: the source, scaled by its alpha, is taken from the destination. |
| `public static const BLEND_MULTIPLY:int = 5` | Blend mode: the source is multiplied with the destination. |
| `public static const BLEND_SCREEN:int = 6` | Blend mode: the inverse of the product of the inverses, which only lightens. |
| `public static const VERTEX_SIZE:int = 24` | Bytes of a vertex: position in 2D, a texture coordinate, a color and the modes. |
| `public static const VERTEX_SHADER:String = ...` | The vertex stage of the batcher's shader, for the shaders a program makes to draw with it. |
| `public static const FRAGMENT_SHADER:String = ...` | The fragment stage of the batcher's shader: the texture times the color, the color with the alpha of the texture, or the color alone, as `mode` says. |
| `public var matrix:Matrix = ...` | The transform of what is drawn next. |

### Methods

#### constructor Batcher

```as
public function Batcher()
```

Recording needs nothing but memory; the window is only needed to draw textures and text, and to `render`.

#### Batcher.setFrameBuffer

```as
public function setFrameBuffer(fb:FrameBuffer):void
```

Draws what `render` draws into this frame buffer; null, as it begins, is the window.

#### Batcher.frameBuffer

```as
public function get frameBuffer():FrameBuffer
```

The frame buffer `render` draws into, or null for the window.

#### Batcher.drawCalls

```as
public function get drawCalls():int
```

Draw calls the last `render` made.

#### Batcher.uploadedBytes

```as
public function get uploadedBytes():int
```

Bytes of vertices and indices the last `render` uploaded.

#### Batcher.vertexCount

```as
public function get vertexCount():int
```

Vertices recorded.

#### Batcher.indexCount

```as
public function get indexCount():int
```

Indices recorded, three for each triangle.

#### Batcher.batchCount

```as
public function get batchCount():int
```

Batches recorded: the draws `render` makes.

#### Batcher.clear

```as
public function clear():void
```

Forgets everything recorded, and puts back the state: no transform, alpha blending, no scissor, the standard shader, the normal mode, a white color and a line width of 1.

#### Batcher.dispose

```as
public function dispose():void
```

Frees the memory the batcher holds, and the textures it made for fonts.

#### Batcher.render

```as
public function render(viewport:Rect = null, scissor:Rect = null, projection:Matrix4 = null):void
```

Draws what was recorded into the frame buffer (`setFrameBuffer`), or the window. The projection maps pixels to the viewport
(all of the frame buffer unless given), or is `projection` when given; `scissor` clips the scissors that were recorded.
It does not clear what it draws into: `OpenGL.clear` does. Needs the window: from its init event on.

#### Batcher.push

```as
public function push():void
```

transform

Saves the transform.

#### Batcher.pop

```as
public function pop():void
```

Restores the saved transform. Throws an Error when nothing was saved.

#### Batcher.resetTransform

```as
public function resetTransform():void
```

Removes the transform.

#### Batcher.translate

```as
public function translate(x:Number, y:Number):void
```

Moves what is drawn next.

#### Batcher.rotate

```as
public function rotate(angle:Number):void
```

Rotates what is drawn next by `angle` radians around the origin.

#### Batcher.scale

```as
public function scale(x:Number, y:Number):void
```

Scales what is drawn next.

#### Batcher.pushBlend

```as
public function pushBlend(mode:int):void
```

state

Selects how what is drawn next is mixed into the frame (`BLEND_*`) until `popBlend`.

#### Batcher.popBlend

```as
public function popBlend():void
```

Goes back to the blend mode before the last `pushBlend`.

#### Batcher.pushScissor

```as
public function pushScissor(x:Number, y:Number, w:Number, h:Number):void
```

Restricts what is drawn next to a rectangle of the target, in pixels (the transform does not apply) until `popScissor`.

#### Batcher.popScissor

```as
public function popScissor():void
```

Goes back to the scissor before the last `pushScissor`.

#### Batcher.pushShader

```as
public function pushShader(program:Shader):void
```

Draws what comes next with a `Shader` (null is the standard one) until `popShader`. A shader for the batcher takes the vertex
stage `VERTEX_SHADER` (or one with the same inputs and outputs), has `uniform sampler2D tex` and gets `mvp` set by `render`.
Its other uniforms are the shader's own: they are sent when `render` uses it, so what is drawn with it has the values it has
then; a shader that must have two values in a frame is two shaders.

#### Batcher.popShader

```as
public function popShader():void
```

Goes back to the shader before the last `pushShader`.

#### Batcher.pushMode

```as
public function pushMode(m:int):void
```

Selects how the textures of what is drawn next are used (`NORMAL`, `WASH` or `FILL`) until `popMode`.

#### Batcher.popMode

```as
public function popMode():void
```

Goes back to the mode before the last `pushMode`.

#### Batcher.setColor

```as
public function setColor(c:Color):void
```

color

Sets the color of what is drawn next (it also tints textures and text).

#### Batcher.color

```as
public function color(r:Number, g:Number, b:Number, a:Number = 1):void
```

Sets the color from components between 0 and 1.

#### Batcher.colorHex

```as
public function colorHex(rgb:int, a:Number = 1):void
```

Sets the color from 0xRRGGBB and an opacity between 0 and 1.

#### Batcher.getColor

```as
public function getColor():Color
```

The current color.

#### Batcher.lineWidth

```as
public function get lineWidth():Number
```

Thickness in pixels of lines and outlines.

#### Batcher.lineWidth

```as
public function set lineWidth(v:Number):void
```

#### Batcher.rect

```as
public function rect(x:Number, y:Number, w:Number, h:Number):void
```

filled shapes

Filled rectangle.

#### Batcher.gradientRect

```as
public function gradientRect(x:Number, y:Number, w:Number, h:Number, topLeft:*, topRight:*, bottomRight:*, bottomLeft:*):void
```

Filled rectangle with the corners colored (top-left, top-right, bottom-right, bottom-left); the current color is kept.

#### Batcher.quad

```as
public function quad(x0:Number, y0:Number, x1:Number, y1:Number, x2:Number, y2:Number, x3:Number, y3:Number):void
```

Filled quad (a convex one, its corners in order) with the current color.

#### Batcher.gradientQuad

```as
public function gradientQuad(x0:Number, y0:Number, x1:Number, y1:Number, x2:Number, y2:Number, x3:Number, y3:Number, c0:*, c1:*, c2:*, c3:*):void
```

Filled quad with each corner colored (a `Color`); the current color is kept.

#### Batcher.roundRect

```as
public function roundRect(x:Number, y:Number, w:Number, h:Number, radius:Number, segments:int = 0):void
```

Filled rectangle with rounded corners of radius `radius`.

#### Batcher.triangle

```as
public function triangle(x1:Number, y1:Number, x2:Number, y2:Number, x3:Number, y3:Number):void
```

Filled triangle.

#### Batcher.gradientTriangle

```as
public function gradientTriangle(x1:Number, y1:Number, x2:Number, y2:Number, x3:Number, y3:Number, c1:*, c2:*, c3:*):void
```

Filled triangle with each corner colored (a `Color`); the current color is kept.

#### Batcher.circle

```as
public function circle(cx:Number, cy:Number, radius:Number, segments:int = 0):void
```

Filled circle; `segments` 0 picks a number that looks round for the radius.

#### Batcher.ellipse

```as
public function ellipse(cx:Number, cy:Number, rx:Number, ry:Number, segments:int = 0):void
```

Filled ellipse.

#### Batcher.pie

```as
public function pie(cx:Number, cy:Number, radius:Number, from:Number, to:Number, segments:int = 0):void
```

Filled pie slice from angle `from` to `to` (radians, clockwise from the right).

#### Batcher.gradientCircle

```as
public function gradientCircle(cx:Number, cy:Number, radius:Number, center:Color, edge:Color, segments:int = 0):void
```

Filled circle with a color at the center and another at the edge (`Color`s); the current color is kept.

#### Batcher.polygon

```as
public function polygon(points:Array):void
```

Filled convex polygon from a flat list of coordinates: [x0, y0, x1, y1, ...].

#### Batcher.point

```as
public function point(x:Number, y:Number):void
```

lines and outlines

A point of the current line width.

#### Batcher.line

```as
public function line(x1:Number, y1:Number, x2:Number, y2:Number):void
```

Line segment.

#### Batcher.lineDashed

```as
public function lineDashed(x1:Number, y1:Number, x2:Number, y2:Number, dash:Number, offset:Number = 0):void
```

Dashed line: `dash` pixels drawn, `dash` skipped, starting `offset` pixels into the pattern.

#### Batcher.polyline

```as
public function polyline(points:Array, closed:Boolean = false):void
```

Connected segments through a flat list of coordinates; `closed` also joins the last point to the first.

#### Batcher.polygonLines

```as
public function polygonLines(points:Array):void
```

Outline of a polygon.

#### Batcher.rectLines

```as
public function rectLines(x:Number, y:Number, w:Number, h:Number):void
```

Rectangle outline.

#### Batcher.rectDashed

```as
public function rectDashed(x:Number, y:Number, w:Number, h:Number, dash:Number, offset:Number = 0):void
```

Dashed rectangle outline: see `lineDashed`.

#### Batcher.roundRectLines

```as
public function roundRectLines(x:Number, y:Number, w:Number, h:Number, radius:Number, segments:int = 0):void
```

Outline of a rectangle with rounded corners.

#### Batcher.triangleLines

```as
public function triangleLines(x1:Number, y1:Number, x2:Number, y2:Number, x3:Number, y3:Number):void
```

Triangle outline.

#### Batcher.quadLines

```as
public function quadLines(x0:Number, y0:Number, x1:Number, y1:Number, x2:Number, y2:Number, x3:Number, y3:Number):void
```

Quad outline.

#### Batcher.circleLines

```as
public function circleLines(cx:Number, cy:Number, radius:Number, segments:int = 0):void
```

Circle outline.

#### Batcher.ellipseLines

```as
public function ellipseLines(cx:Number, cy:Number, rx:Number, ry:Number, segments:int = 0):void
```

Ellipse outline.

#### Batcher.arcLines

```as
public function arcLines(cx:Number, cy:Number, radius:Number, from:Number, to:Number, segments:int = 0):void
```

Arc outline from angle `from` to `to` (radians, clockwise from the right).

#### Batcher.checkered

```as
public function checkered(x:Number, y:Number, w:Number, h:Number, cell:Number, first:Color, second:Color):void
```

Two colors in squares of `cell` pixels over a rectangle: the first in the top-left one.

#### Batcher.texture

```as
public function texture(tex:Texture, x:Number, y:Number, scale:Number = 1):void
```

images

Draws the texture `tex` with its top-left corner at (x, y), scaled by `scale`.

#### Batcher.textureRegion

```as
public function textureRegion(tex:Texture, sx:Number, sy:Number, sw:Number, sh:Number, x:Number, y:Number, scale:Number = 1):void
```

Draws the part (sx, sy, sw, sh) of `tex` at (x, y), scaled by `scale`.

#### Batcher.textureRect

```as
public function textureRect(tex:Texture, sx:Number, sy:Number, sw:Number, sh:Number, dx:Number, dy:Number, dw:Number, dh:Number):void
```

Stretches the part (sx, sy, sw, sh) of `tex` over the rectangle (dx, dy, dw, dh); a negative size mirrors it.

#### Batcher.textureEx

```as
public function textureEx(tex:Texture, x:Number, y:Number, rotation:Number = 0, sx:Number = 1, sy:Number = 1, ox:Number = 0, oy:Number = 0):void
```

Draws `tex` at (x, y) turned by `rotation` radians and scaled around the point (ox, oy) of the texture.

#### Batcher.nineSlice

```as
public function nineSlice(tex:Texture, sx:Number, sy:Number, sw:Number, sh:Number, left:Number, top:Number, right:Number, bottom:Number, dx:Number, dy:Number, dw:Number, dh:Number):void
```

Draws a stretchable frame: the part (sx, sy, sw, sh) of `tex` is cut in nine by the borders (left, top, right, bottom)
and fills (dx, dy, dw, dh), the corners keeping their size.

#### Batcher.image

```as
public function image(tex:Texture, source:Rect, x:Number, y:Number):void
```

Draws the part `source` (in pixels) of `tex` with its top-left corner at (x, y), in the current color and mode.

#### Batcher.imageEx

```as
public function imageEx(tex:Texture, source:Rect, frame:Rect, x:Number, y:Number, originX:Number = 0, originY:Number = 0, scaleX:Number = 1, scaleY:Number = 1, rotation:Number = 0, flipX:Boolean = false):void
```

Draws the part `source` of `tex` as an image that was trimmed: `frame` is the untrimmed bounds, in the pixels of its own corner,
with the offset of the trimmed part in it (negative, as `Atlas` gives it; null for none). The frame's top-left corner is at
(x, y), and the image is turned by `rotation` radians and scaled (by `scaleX` and `scaleY`) around the point (originX, originY)
of the frame; a `flipX` mirrors it.

#### Batcher.print

```as
public function print(font:Font, text:String, x:Number, y:Number, scale:Number = 1):void
```

text

Draws `text` with the top-left corner at (x, y); "\n" starts a new line.

#### Batcher.text

```as
public function text(t:Text, x:Number, y:Number):void
```

Draws a laid out `Text` with the top-left corner at (x, y), with its shadow and outline when it has them.

#### Batcher.gui

```as
public function gui(g:GUI):void
```

Draws the windows of a finished `GUI` frame (its `commands`). The color, line width and scissor are restored afterwards.

#### Batcher.unload

```as
public function unload(font:Font):void
```

Frees the texture the batcher made for a font (it is made again if the font is drawn again). Do it when nothing recorded uses it: after `render`, or after `clear`.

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

## FrameBuffer

```as
public class FrameBuffer
```

A place to draw to that is not the window: a texture with a framebuffer behind it, and a depth buffer when asked. Select it with
`Batcher.setFrameBuffer` (or `FrameBuffer.bind` for what is drawn with `OpenGL`), draw, and draw its `texture` like any other.

<pre>
var picture:FrameBuffer = new FrameBuffer(240, 135);
batcher.setFrameBuffer(picture);
batcher.render();
batcher.setFrameBuffer(null);
batcher.texture(picture.texture, 0, 0, 4);
</pre>

### Properties

| Member | Description |
|---|---|
| `public var texture:Texture` | The color it draws into; sample it with the v coordinate inverted (`Texture.flipped`, which `Batcher` knows). |
| `public var id:int` | The name of the framebuffer in OpenGL. |
| `public var depth:int` | The name of the depth buffer, or 0. |

### Methods

#### constructor FrameBuffer

```as
public function FrameBuffer(width:int, height:int, smooth:Boolean = false, withDepth:Boolean = false)
```

Makes it: nearest sampling unless `smooth`, and a depth buffer when `withDepth`. Needs the window (the init event on). Throws an Error when the driver refuses.

#### FrameBuffer.bound

```as
public static function get bound():FrameBuffer
```

The frame buffer being drawn into, or null for the window.

#### FrameBuffer.bind

```as
public static function bind(fb:FrameBuffer):void
```

Draws the following into a frame buffer (null for the window), with the viewport over all of it, and ends the scissor.

#### FrameBuffer.currentWidth

```as
public static function currentWidth():int
```

Width in pixels of what is drawn into: the frame buffer, or the window.

#### FrameBuffer.currentHeight

```as
public static function currentHeight():int
```

Height in pixels of what is drawn into: the frame buffer, or the window.

#### FrameBuffer.clear

```as
public static function clear(c:Color):void
```

Clears what is drawn into (and its depth) with a color, discarding what was drawn before. The scissor does not apply.

#### FrameBuffer.width

```as
public function get width():int
```

Width in pixels.

#### FrameBuffer.height

```as
public function get height():int
```

Height in pixels.

#### FrameBuffer.dispose

```as
public function dispose():void
```

Frees it, and its texture.

## OpenGL

```as
public class OpenGL
```

OpenGL ES 3, as the program gets it: the constants, and every function the runtime loads as a static method with the name it
has in C without the `gl` (`OpenGL.clear(OpenGL.COLOR_BUFFER_BIT)`). Nothing else: no state, no helpers. A pointer argument is an
address in linear memory, as `ByteArray.pointer` or `mem_alloc` give it, and a function that takes an array of names takes one
name. `Texture`, `FrameBuffer` and `Shader` make and keep what takes many calls, and `Batcher` draws on top of them. It needs the
window: from its init event on.

<pre>
OpenGL.clearColor(0.1, 0.1, 0.2, 1);
OpenGL.clear(OpenGL.COLOR_BUFFER_BIT);
</pre>

### Properties

| Member | Description |
|---|---|
| `public static const DEPTH_BUFFER_BIT:int = 256` |  |
| `public static const COLOR_BUFFER_BIT:int = 16384` |  |
| `public static const TRIANGLES:int = 4` |  |
| `public static const LINES:int = 1` |  |
| `public static const BLEND:int = 3042` |  |
| `public static const CULL_FACE:int = 2884` |  |
| `public static const DEPTH_TEST:int = 2929` |  |
| `public static const SCISSOR_TEST:int = 3089` |  |
| `public static const LESS:int = 513` |  |
| `public static const LEQUAL:int = 515` |  |
| `public static const ZERO:int = 0` |  |
| `public static const ONE:int = 1` |  |
| `public static const SRC_COLOR:int = 768` |  |
| `public static const ONE_MINUS_SRC_COLOR:int = 769` |  |
| `public static const SRC_ALPHA:int = 770` |  |
| `public static const ONE_MINUS_SRC_ALPHA:int = 771` |  |
| `public static const DST_COLOR:int = 774` |  |
| `public static const FUNC_ADD:int = 32774` |  |
| `public static const FUNC_REVERSE_SUBTRACT:int = 32779` |  |
| `public static const BYTE:int = 5120` |  |
| `public static const UNSIGNED_BYTE:int = 5121` |  |
| `public static const UNSIGNED_INT:int = 5125` |  |
| `public static const FLOAT:int = 5126` |  |
| `public static const RED:int = 6403` |  |
| `public static const RGB:int = 6407` |  |
| `public static const RGBA:int = 6408` |  |
| `public static const RGBA8:int = 32856` |  |
| `public static const TEXTURE_2D:int = 3553` |  |
| `public static const TEXTURE0:int = 33984` |  |
| `public static const TEXTURE_MAG_FILTER:int = 10240` |  |
| `public static const TEXTURE_MIN_FILTER:int = 10241` |  |
| `public static const TEXTURE_WRAP_S:int = 10242` |  |
| `public static const TEXTURE_WRAP_T:int = 10243` |  |
| `public static const NEAREST:int = 9728` |  |
| `public static const LINEAR:int = 9729` |  |
| `public static const CLAMP_TO_EDGE:int = 33071` |  |
| `public static const REPEAT:int = 10497` |  |
| `public static const UNPACK_ALIGNMENT:int = 3317` |  |
| `public static const ARRAY_BUFFER:int = 34962` |  |
| `public static const ELEMENT_ARRAY_BUFFER:int = 34963` |  |
| `public static const STATIC_DRAW:int = 35044` |  |
| `public static const DYNAMIC_DRAW:int = 35048` |  |
| `public static const STREAM_DRAW:int = 35040` |  |
| `public static const FRAMEBUFFER:int = 36160` |  |
| `public static const RENDERBUFFER:int = 36161` |  |
| `public static const COLOR_ATTACHMENT0:int = 36064` |  |
| `public static const DEPTH_ATTACHMENT:int = 36096` |  |
| `public static const DEPTH_COMPONENT16:int = 33189` |  |
| `public static const FRAMEBUFFER_COMPLETE:int = 36053` |  |
| `public static const VERTEX_SHADER:int = 35633` |  |
| `public static const FRAGMENT_SHADER:int = 35632` |  |
| `public static const COMPILE_STATUS:int = 35713` |  |
| `public static const LINK_STATUS:int = 35714` |  |
| `public static const INT:int = 5124` |  |
| `public static const FLOAT_VEC2:int = 35664` |  |
| `public static const FLOAT_VEC3:int = 35665` |  |
| `public static const FLOAT_VEC4:int = 35666` |  |
| `public static const FLOAT_MAT4:int = 35676` |  |
| `public static const BOOL:int = 35670` |  |
| `public static const SAMPLER_2D:int = 35678` |  |
| `public static const ACTIVE_UNIFORMS:int = 35718` |  |
| `public static const ACTIVE_ATTRIBUTES:int = 35721` |  |
| `public static const VENDOR:int = 7936` |  |
| `public static const RENDERER:int = 7937` |  |
| `public static const VERSION:int = 7938` |  |
| `public static const SHADING_LANGUAGE_VERSION:int = 35724` |  |
| `public static const MAX_TEXTURE_SIZE:int = 3379` |  |
| `public static const VIEWPORT:int = 2978` |  |
| `public static const NO_ERROR:int = 0` |  |

### Methods

#### OpenGL.enable

```as
public static native function enable(cap:int):void
```

#### OpenGL.disable

```as
public static native function disable(cap:int):void
```

#### OpenGL.clearDepthf

```as
public static native function clearDepthf(depth:Number):void
```

#### OpenGL.clear

```as
public static native function clear(mask:int):void
```

#### OpenGL.depthFunc

```as
public static native function depthFunc(func:int):void
```

#### OpenGL.depthMask

```as
public static native function depthMask(flag:int):void
```

#### OpenGL.bindVertexArray

```as
public static native function bindVertexArray(array:int):void
```

#### OpenGL.enableVertexAttribArray

```as
public static native function enableVertexAttribArray(index:int):void
```

#### OpenGL.activeTexture

```as
public static native function activeTexture(texture:int):void
```

#### OpenGL.useProgram

```as
public static native function useProgram(program:int):void
```

#### OpenGL.compileShader

```as
public static native function compileShader(shader:int):void
```

#### OpenGL.deleteShader

```as
public static native function deleteShader(shader:int):void
```

#### OpenGL.deleteProgram

```as
public static native function deleteProgram(program:int):void
```

#### OpenGL.linkProgram

```as
public static native function linkProgram(program:int):void
```

#### OpenGL.blendEquationSeparate

```as
public static native function blendEquationSeparate(rgb:int, alpha:int):void
```

#### OpenGL.bindBuffer

```as
public static native function bindBuffer(target:int, buffer:int):void
```

#### OpenGL.bindTexture

```as
public static native function bindTexture(target:int, texture:int):void
```

#### OpenGL.pixelStorei

```as
public static native function pixelStorei(pname:int, param:int):void
```

#### OpenGL.bindFramebuffer

```as
public static native function bindFramebuffer(target:int, framebuffer:int):void
```

#### OpenGL.bindRenderbuffer

```as
public static native function bindRenderbuffer(target:int, renderbuffer:int):void
```

#### OpenGL.uniform1i

```as
public static native function uniform1i(location:int, v0:int):void
```

#### OpenGL.uniform1f

```as
public static native function uniform1f(location:int, v0:Number):void
```

#### OpenGL.attachShader

```as
public static native function attachShader(program:int, shader:int):void
```

#### OpenGL.drawArrays

```as
public static native function drawArrays(mode:int, first:int, count:int):void
```

#### OpenGL.texParameteri

```as
public static native function texParameteri(target:int, pname:int, param:int):void
```

#### OpenGL.uniform2f

```as
public static native function uniform2f(location:int, v0:Number, v1:Number):void
```

#### OpenGL.blendFuncSeparate

```as
public static native function blendFuncSeparate(srcRgb:int, dstRgb:int, srcAlpha:int, dstAlpha:int):void
```

#### OpenGL.viewport

```as
public static native function viewport(x:int, y:int, w:int, h:int):void
```

#### OpenGL.scissor

```as
public static native function scissor(x:int, y:int, w:int, h:int):void
```

#### OpenGL.clearColor

```as
public static native function clearColor(r:Number, g:Number, b:Number, a:Number):void
```

#### OpenGL.colorMask

```as
public static native function colorMask(r:int, g:int, b:int, a:int):void
```

#### OpenGL.uniform3f

```as
public static native function uniform3f(location:int, v0:Number, v1:Number, v2:Number):void
```

#### OpenGL.renderbufferStorage

```as
public static native function renderbufferStorage(target:int, format:int, w:int, h:int):void
```

#### OpenGL.framebufferRenderbuffer

```as
public static native function framebufferRenderbuffer(target:int, attachment:int, rbTarget:int, renderbuffer:int):void
```

#### OpenGL.framebufferTexture2D

```as
public static native function framebufferTexture2D(target:int, attachment:int, texTarget:int, texture:int, level:int):void
```

#### OpenGL.uniform4f

```as
public static native function uniform4f(location:int, v0:Number, v1:Number, v2:Number, v3:Number):void
```

#### OpenGL.getError

```as
public static native function getError():int
```

#### OpenGL.createProgram

```as
public static native function createProgram():int
```

#### OpenGL.checkFramebufferStatus

```as
public static native function checkFramebufferStatus(target:int):int
```

#### OpenGL.createShader

```as
public static native function createShader(type:int):int
```

#### OpenGL.genBuffer

```as
public static native function genBuffer():int
```

#### OpenGL.deleteBuffer

```as
public static native function deleteBuffer(name:int):void
```

#### OpenGL.genVertexArray

```as
public static native function genVertexArray():int
```

#### OpenGL.deleteVertexArray

```as
public static native function deleteVertexArray(name:int):void
```

#### OpenGL.genTexture

```as
public static native function genTexture():int
```

#### OpenGL.deleteTexture

```as
public static native function deleteTexture(name:int):void
```

#### OpenGL.genFramebuffer

```as
public static native function genFramebuffer():int
```

#### OpenGL.deleteFramebuffer

```as
public static native function deleteFramebuffer(name:int):void
```

#### OpenGL.genRenderbuffer

```as
public static native function genRenderbuffer():int
```

#### OpenGL.deleteRenderbuffer

```as
public static native function deleteRenderbuffer(name:int):void
```

#### OpenGL.drawElements

```as
public static native function drawElements(mode:int, count:int, type:int, offset:int):void
```

#### OpenGL.vertexAttribPointer

```as
public static native function vertexAttribPointer(index:int, size:int, type:int, normalized:int, stride:int, offset:int):void
```

#### OpenGL.bufferData

```as
public static native function bufferData(target:int, size:int, data:int, usage:int):void
```

#### OpenGL.bufferSubData

```as
public static native function bufferSubData(target:int, offset:int, size:int, data:int):void
```

#### OpenGL.texImage2D

```as
public static native function texImage2D(target:int, level:int, internalFormat:int, w:int, h:int, border:int, format:int, type:int, pixels:int):void
```

#### OpenGL.texSubImage2D

```as
public static native function texSubImage2D(target:int, level:int, x:int, y:int, w:int, h:int, format:int, type:int, pixels:int):void
```

#### OpenGL.readPixels

```as
public static native function readPixels(x:int, y:int, w:int, h:int, format:int, type:int, pixels:int):void
```

#### OpenGL.shaderSource

```as
public static native function shaderSource(shader:int, source:String):void
```

#### OpenGL.getShaderiv

```as
public static native function getShaderiv(shader:int, pname:int):int
```

#### OpenGL.getProgramiv

```as
public static native function getProgramiv(program:int, pname:int):int
```

#### OpenGL.getShaderInfoLog

```as
public static native function getShaderInfoLog(shader:int, buffer:int, size:int):int
```

#### OpenGL.getProgramInfoLog

```as
public static native function getProgramInfoLog(program:int, buffer:int, size:int):int
```

#### OpenGL.bindAttribLocation

```as
public static native function bindAttribLocation(program:int, index:int, name:String):void
```

#### OpenGL.getUniformLocation

```as
public static native function getUniformLocation(program:int, name:String):int
```

#### OpenGL.getAttribLocation

```as
public static native function getAttribLocation(program:int, name:String):int
```

#### OpenGL.getActiveUniform

```as
public static native function getActiveUniform(program:int, index:int, buffer:int, size:int, info:int):int
```

Writes the name of the active uniform `index` to `buffer` (`size` bytes) and its size and type, two 32-bit integers, to `info`; returns the length of the name.

#### OpenGL.getActiveAttrib

```as
public static native function getActiveAttrib(program:int, index:int, buffer:int, size:int, info:int):int
```

The same for the active attribute `index`.

#### OpenGL.uniform4fv

```as
public static native function uniform4fv(location:int, count:int, values:int):void
```

#### OpenGL.uniformMatrix4fv

```as
public static native function uniformMatrix4fv(location:int, count:int, transpose:int, values:int):void
```

#### OpenGL.getInteger

```as
public static native function getInteger(pname:int):int
```

#### OpenGL.getString

```as
public static native function getString(name:int, buffer:int, size:int):int
```

#### constructor OpenGL

```as
public function OpenGL()
```

## Shader

```as
public class Shader
```

A program of the graphics card: the GLSL ES 3.00 source of its two stages, built the first time it is used (so one can be made
before the window exists). When it is built it is asked what it has, once, and keeps the answer: the uniforms and the
attributes the program really uses, with their names, types, sizes and places. The values of the uniforms are the shader's too:
`setFloat` and the others keep a value, and `use` sends the ones that changed to the card. A shader is used by whatever draws,
and knows nothing of it. Setting a uniform needs the program built, so from the window's init event on; a uniform the program
does not have (or the compiler took out) is skipped. What is not a float, an integer, a vector of floats or a `mat4` is set with
`OpenGL` after `use`.

<pre>
var shader:Shader = new Shader(vertexSource, fragmentSource);
shader.setFloat("time", 2.5);
shader.setVec4("tint", 1, 0.5, 0.5, 1);
shader.use();
</pre>

### Methods

#### constructor Shader

```as
public function Shader(vertex:String, fragment:String)
```

Keeps the source of the two stages; they are compiled when the shader is first used.

#### Shader.program

```as
public function get program():int
```

The name of the program in OpenGL. It is built now if it was not: throws an Error with the log of the driver when it does not build.

#### Shader.use

```as
public function use():void
```

Makes it the program in use, and sends the uniforms whose value changed since they were sent.

#### Shader.setFloat

```as
public function setFloat(name:String, x:Number):void
```

Sets a float uniform.

#### Shader.setInt

```as
public function setInt(name:String, x:int):void
```

Sets an integer uniform, or the unit of a sampler.

#### Shader.setVec2

```as
public function setVec2(name:String, x:Number, y:Number):void
```

Sets a vec2 uniform.

#### Shader.setVec3

```as
public function setVec3(name:String, x:Number, y:Number, z:Number):void
```

Sets a vec3 uniform.

#### Shader.setVec4

```as
public function setVec4(name:String, x:Number, y:Number, z:Number, w:Number):void
```

Sets a vec4 uniform.

#### Shader.setMatrix

```as
public function setMatrix(name:String, matrix:Matrix4):void
```

Sets a mat4 uniform to the values of a matrix.

#### Shader.uniformCount

```as
public function get uniformCount():int
```

How many uniforms the program has (an array is one, named as OpenGL names it: `values[0]`).

#### Shader.uniformName

```as
public function uniformName(index:int):String
```

The name of the uniform `index`.

#### Shader.uniformType

```as
public function uniformType(index:int):int
```

The type of the uniform `index`, as OpenGL numbers it (`GL_FLOAT_VEC4`...).

#### Shader.uniformSize

```as
public function uniformSize(index:int):int
```

The size of the uniform `index`: its number of elements when it is an array, else 1.

#### Shader.uniformLocation

```as
public function uniformLocation(name:String):int
```

Where the uniform called `name` is in the program, or -1 when it has none (or the compiler took it out).

#### Shader.attributeCount

```as
public function get attributeCount():int
```

How many attributes the program has.

#### Shader.attributeName

```as
public function attributeName(index:int):String
```

The name of the attribute `index`.

#### Shader.attributeType

```as
public function attributeType(index:int):int
```

The type of the attribute `index`, as OpenGL numbers it.

#### Shader.attributeLocation

```as
public function attributeLocation(name:String):int
```

Where the attribute called `name` is, or -1 when the program has none.

#### Shader.uniformNumber

```as
public function uniformNumber(index:int, component:int = 0):Number
```

The number `component` (from 0) of the value the uniform `index` was last set to.

#### Shader.dispose

```as
public function dispose():void
```

Frees the program; using the shader builds it again.

## Texture

```as
public class Texture
```

An image in video memory: the name OpenGL gave it and its size. Needs the window: from its init event on. `Batcher` draws from
it; a `FrameBuffer` has one that it draws into.

<pre>
var hero:Texture = new Texture(image.data.pointer, image.width, image.height);
batcher.texture(hero, 40, 40);
hero.dispose();
</pre>

### Properties

| Member | Description |
|---|---|
| `public var id:int` | The name of the texture in OpenGL. |
| `public var width:int` | Width in pixels. |
| `public var height:int` | Height in pixels. |
| `public var flipped:Boolean` | True when it is stored upside down (what a `FrameBuffer` draws into is): sample it with the v coordinate inverted, as `Batcher` does. |

### Methods

#### constructor Texture

```as
public function Texture(pixels:int, width:int, height:int, smooth:Boolean = false)
```

Uploads RGBA pixels (`pixels` is a pointer into linear memory, `width * height * 4` bytes, the first row on top); a `pixels` of
0 makes it blank. Sampling is nearest unless `smooth`. Throws an Error when the driver says it is wrong.

#### Texture.dispose

```as
public function dispose():void
```

Frees it.

