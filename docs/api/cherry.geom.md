---
title: cherry.geom
parent: API Reference
nav_order: 3
---

# package `cherry.geom`

| Name | Kind | Summary |
|---|---|---|
| [Rect](#rect) | class | Axis-aligned rectangle. |
| [Vec2](#vec2) | class | Two-dimensional vector. |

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

