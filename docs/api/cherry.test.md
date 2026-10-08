---
title: cherry.test
parent: API Reference
nav_order: 12
---

# package `cherry.test`

| Name | Kind | Summary |
|---|---|---|
| [Assert](#assert) | class | Checks for tests: each one throws an Error that names the check when it fails, so a failing check ends the program with a failure status. |

## Assert

```as
public class Assert
```

Checks for tests: each one throws an Error that names the check when it fails, so a failing check ends the program with a failure status.

### Methods

#### Assert.eq

```as
public static function eq(label:String, expected:*, actual:*):void
```

`actual` must be strictly equal to `expected`; two NaN match, and numbers closer than 1e-7 match.

#### Assert.isTrue

```as
public static function isTrue(label:String, actual:*):void
```

`actual` must be true.

#### Assert.isFalse

```as
public static function isFalse(label:String, actual:*):void
```

`actual` must be false.

#### Assert.isNull

```as
public static function isNull(label:String, actual:*):void
```

`actual` must be null.

#### Assert.throws

```as
public static function throws(label:String, prefix:String, run:Function):void
```

`run` must throw an error whose text (`toString()`) starts with `prefix`.

#### constructor Assert

```as
public function Assert()
```

