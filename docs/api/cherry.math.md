---
title: cherry.math
parent: API Reference
nav_order: 10
---

# package `cherry.math`

| Name | Kind | Summary |
|---|---|---|
| [Matrix](#matrix) | class | A 2D transform: a point (x, y) goes to (`a * x + c * y + tx`, `b * x + d * y + ty`). |
| [Matrix4](#matrix4) | class | A 4x4 matrix of the kind graphics uses: `m` holds the sixteen values column by column, so the element of row `r` and column `c` is `m[c * 4 + r]`, and a point is multiplied from the right. |
| [Rect](#rect) | class | Axis-aligned rectangle. |
| [Rng](#rng) | class | A small pseudo-random number generator (xorshift32) that gives the same numbers for the same seed, so a procedural result can be repeated: a level, the look of a tile. |
| [Vec2](#vec2) | class | Two-dimensional vector. |

## Matrix

```as
public class Matrix
```

A 2D transform: a point (x, y) goes to (`a * x + c * y + tx`, `b * x + d * y + ty`). It starts as the identity. The transforms
multiply this matrix by the new one, so what comes last in the code applies first to a point (`translate` then `rotate` turns
around the new origin). Every method returns this matrix, except the ones that read it.

### Properties

| Member | Description |
|---|---|
| `public var a:Number = 1` |  |
| `public var b:Number = 0` |  |
| `public var c:Number = 0` |  |
| `public var d:Number = 1` |  |
| `public var tx:Number = 0` |  |
| `public var ty:Number = 0` |  |

### Methods

#### constructor Matrix

```as
public function Matrix(a:Number = 1, b:Number = 0, c:Number = 0, d:Number = 1, tx:Number = 0, ty:Number = 0)
```

#### Matrix.identity

```as
public function identity():Matrix
```

Makes this the identity.

#### Matrix.copy

```as
public function copy(o:Matrix):Matrix
```

Copies the values of `o`.

#### Matrix.clone

```as
public function clone():Matrix
```

A copy of this matrix.

#### Matrix.multiply

```as
public function multiply(o:Matrix):Matrix
```

Multiplies this matrix by `o` (`o` applies first).

#### Matrix.translate

```as
public function translate(x:Number, y:Number):Matrix
```

Multiplies by a translation.

#### Matrix.rotate

```as
public function rotate(angle:Number):Matrix
```

Multiplies by a rotation of `angle` radians (clockwise on a screen whose y grows downward).

#### Matrix.scale

```as
public function scale(x:Number, y:Number):Matrix
```

Multiplies by a scale.

#### Matrix.transformX

```as
public function transformX(x:Number, y:Number):Number
```

The x of the point (x, y) after the transform.

#### Matrix.transformY

```as
public function transformY(x:Number, y:Number):Number
```

The y of the point (x, y) after the transform.

## Matrix4

```as
public class Matrix4
```

A 4x4 matrix of the kind graphics uses: `m` holds the sixteen values column by column, so the element of row `r` and column `c`
is `m[c * 4 + r]`, and a point is multiplied from the right. It starts as the identity. The transforms multiply this matrix
by the new one (`translate` then `rotate` turns first), and the projections replace it. Every method returns this matrix.

### Properties

| Member | Description |
|---|---|
| `public var m:Vector.<Number> = ...` | The values, column by column. |

### Methods

#### Matrix4.identity

```as
public function identity():Matrix4
```

Makes this the identity.

#### Matrix4.copy

```as
public function copy(o:Matrix4):Matrix4
```

Copies the values of `o`.

#### Matrix4.clone

```as
public function clone():Matrix4
```

A copy of this matrix.

#### Matrix4.multiply

```as
public function multiply(o:Matrix4):Matrix4
```

Multiplies this matrix by `o` (`o` applies first).

#### Matrix4.translate

```as
public function translate(x:Number, y:Number, z:Number = 0):Matrix4
```

Multiplies by a translation.

#### Matrix4.scale

```as
public function scale(x:Number, y:Number, z:Number = 1):Matrix4
```

Multiplies by a scale.

#### Matrix4.rotate

```as
public function rotate(angle:Number, x:Number = 0, y:Number = 0, z:Number = 1):Matrix4
```

Multiplies by a rotation of `angle` radians around the axis (x, y, z), counterclockwise when the axis points at the viewer.

#### Matrix4.ortho

```as
public function ortho(left:Number, right:Number, bottom:Number, top:Number, near:Number, far:Number):Matrix4
```

Becomes an orthographic projection of the box between the planes.

#### Matrix4.frustum

```as
public function frustum(left:Number, right:Number, bottom:Number, top:Number, near:Number, far:Number):Matrix4
```

Becomes a perspective projection from a frustum; `near` and `far` are distances in front of the viewer.

#### Matrix4.perspective

```as
public function perspective(fovY:Number, aspect:Number, near:Number, far:Number):Matrix4
```

Becomes a perspective projection looking down -z; `fovY` is the vertical field of view in radians.

#### Matrix4.store

```as
public function store(pointer:int):void
```

Writes the values as sixteen floats at `pointer` in linear memory, ready for a native.

#### constructor Matrix4

```as
public function Matrix4()
```

## Rect

```as
public class Rect
```

Axis-aligned rectangle.

### Properties

| Member | Description |
|---|---|
| `public var x:Number` | Left edge. |
| `public var y:Number` | Top edge. |
| `public var width:Number` | Width. |
| `public var height:Number` | Height. |

### Methods

#### constructor Rect

```as
public function Rect(x:Number = 0, y:Number = 0, width:Number = 0, height:Number = 0)
```

#### Rect.getRight

```as
public function getRight():Number
```

The x of the right edge.

#### Rect.getBottom

```as
public function getBottom():Number
```

The y of the bottom edge.

#### Rect.contains

```as
public function contains(px:Number, py:Number):Boolean
```

True when the point (px, py) is inside.

#### Rect.intersects

```as
public function intersects(o:Rect):Boolean
```

True when the rectangles overlap.

## Rng

```as
public class Rng
```

A small pseudo-random number generator (xorshift32) that gives the same numbers for the same seed, so a procedural result
can be repeated: a level, the look of a tile. `Rng.fromTime()` is for what has to differ every time.

<pre>
var rng:Rng = new Rng(tileX + tileY * columns);
var variant:int = rng.integer(4);
</pre>

### Methods

#### constructor Rng

```as
public function Rng(seed:int = 1)
```

#### Rng.fromTime

```as
public static function fromTime():Rng
```

A generator that starts from the clock, so it gives other numbers every run.

#### Rng.reset

```as
public function reset(seed:int):void
```

Starts over from `seed`.

#### Rng.next

```as
public function next():int
```

The next 32 bits.

#### Rng.integer

```as
public function integer(max:int):int
```

A whole number from 0 up to, not including, `max`.

#### Rng.between

```as
public function between(min:int, max:int):int
```

A whole number from `min` up to, not including, `max`.

#### Rng.fraction

```as
public function fraction():Number
```

A number from 0 up to, not including, 1.

#### Rng.chance

```as
public function chance(probability:Number):Boolean
```

True with the given probability, from 0 to 1.

#### Rng.sign

```as
public function sign():int
```

-1 or 1.

## Vec2

```as
public class Vec2
```

Two-dimensional vector. Operations return new vectors.

### Properties

| Member | Description |
|---|---|
| `public var x:Number` | Horizontal component. |
| `public var y:Number` | Vertical component. |

### Methods

#### constructor Vec2

```as
public function Vec2(x:Number = 0, y:Number = 0)
```

#### Vec2.set

```as
public function set(x:Number, y:Number):Vec2
```

Sets both components and returns this vector.

#### Vec2.clone

```as
public function clone():Vec2
```

A copy of this vector.

#### Vec2.add

```as
public function add(o:Vec2):Vec2
```

Sum of this vector and `o`.

#### Vec2.sub

```as
public function sub(o:Vec2):Vec2
```

Difference between this vector and `o`.

#### Vec2.scale

```as
public function scale(s:Number):Vec2
```

This vector multiplied by `s`.

#### Vec2.dot

```as
public function dot(o:Vec2):Number
```

Dot product with `o`.

#### Vec2.length

```as
public function length():Number
```

Length of the vector.

#### Vec2.distance

```as
public function distance(o:Vec2):Number
```

Distance to the point `o`.

#### Vec2.normalize

```as
public function normalize():Vec2
```

Unit vector with the same direction (zero stays zero).

#### Vec2.toString

```as
public function toString():String
```

"(x, y)"

