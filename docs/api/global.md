---
title: global
parent: API Reference
nav_order: 1
---

## Global scope

| Name | Kind | Summary |
|---|---|---|
| [ArgumentError](#argumenterror) | class | An argument had an invalid value. |
| [Array](#array) | class | Ordered list of values of any type, indexed from zero. |
| [Boolean](#boolean) | class | `true` or `false`. |
| [ByteArray](#bytearray) | class | A growable sequence of bytes with a read/write cursor. |
| [Date](#date) | class | A point in time with millisecond precision (UTC milliseconds since 1970-01-01). |
| [DefinitionError](#definitionerror) | class | A definition (a class or a function) could not be found or is invalid. |
| [EOFError](#eoferror) | class | A read went past the end of the data. |
| [Endian](#endian) | class | Byte order of the multi-byte reads and writes of a ByteArray. |
| [Error](#error) | class | Base class of every runtime error. |
| [EvalError](#evalerror) | class | Misuse of eval(). |
| [Function](#function) | class | A function value: a closure, or a method taken from an object. |
| [IOError](#ioerror) | class | An input or output operation failed. |
| [JSON](#json) | class | JSON text conversion: JSON.stringify(value) and JSON.parse(text). |
| [Math](#math) | class | Mathematical constants and functions. |
| [Number](#number) | class | 64-bit floating point number. |
| [Object](#object) | class | The root of every class. |
| [RangeError](#rangeerror) | class | An index or value is outside the accepted range. |
| [ReferenceError](#referenceerror) | class | A reference to an undefined property or variable. |
| [RegExp](#regexp) | class | Regular expression with the AS3/JavaScript syntax: alternation, groups (capturing, `(?:...)`, lookahead `(?=...)` / `(?!...)`), classes, the shorthand classes, anchors, `\b`, back-references and the greedy/lazy quantifiers `* + ? {n,m}`. |
| [SecurityError](#securityerror) | class | A security violation. |
| [String](#string) | class | Text: a sequence of characters stored as UTF-8 bytes. |
| [SyntaxError](#syntaxerror) | class | Text that cannot be parsed. |
| [TypeError](#typeerror) | class | A value is not of the expected type, or a null reference was used. |
| [URIError](#urierror) | class | A malformed URI. |
| [UninitializedError](#uninitializederror) | class | A variable was used before it was given a value. |
| [UnsupportedError](#unsupportederror) | class | An operation is not supported by this object. |
| [Vector](#vector) | class | Typed, dense list: `Vector.<int>`, `Vector.<String>`, ... |
| [VerifyError](#verifyerror) | class | Invalid bytecode. |
| [WeakRef](#weakref) | class | A reference that does not keep its target alive. |
| [int](#int) | class | Constants of the 32-bit signed integer type. |
| [uint](#uint) | class | Constants of the 32-bit unsigned integer type. |
| [clearInterval](#clearinterval) | function | Cancels a setInterval(). |
| [clearTimeout](#cleartimeout) | function | Cancels a setTimeout(). |
| [decodeURI](#decodeuri) | function | Reverses encodeURI (reserved characters stay escaped). |
| [decodeURIComponent](#decodeuricomponent) | function | Reverses encodeURIComponent. |
| [encodeURI](#encodeuri) | function | Escapes a whole URI: like encodeURIComponent but keeps ; / ? : @ & = + $ , #. |
| [encodeURIComponent](#encodeuricomponent) | function | Escapes every character except letters, digits and - _ . |
| [escape](#escape) | function | Legacy escaping: everything but letters, digits and @ * _ + - . |
| [getTimer](#gettimer) | function | Milliseconds elapsed since the program started. |
| [isFinite](#isfinite) | function | True when `n` is neither NaN nor infinite. |
| [isNaN](#isnan) | function | True when `n` is NaN. |
| [print](#print) | function | Same as trace(). |
| [setInterval](#setinterval) | function | Calls `closure(args)` every `delay` milliseconds until clearInterval(); returns the id. |
| [setTimeout](#settimeout) | function | Calls `closure(args)` once after `delay` milliseconds; returns an id for clearTimeout(). |
| [trace](#trace) | function | Prints the values separated by spaces, followed by a newline. |
| [unescape](#unescape) | function | Reverses escape. |
| [weakClear](#weakclear) | function | Called when `target` is freed: every weak reference to it becomes null. |

## ArgumentError

```as
public class ArgumentError extends Error
```

An argument had an invalid value.

### Methods

#### constructor ArgumentError

```as
public function ArgumentError(message:String = "", id:int = 0)
```

## Array

```as
public class Array
```

Ordered list of values of any type, indexed from zero.
Reading past the end gives null; writing past the end grows the array.

### Properties

| Member | Description |
|---|---|
| `public static const CASEINSENSITIVE:int = 1` | Sort option: ignore case when comparing strings. |
| `public static const DESCENDING:int = 2` | Sort option: sort from the highest value to the lowest. |
| `public static const NUMERIC:int = 16` | Sort option: compare the values as numbers. |
| `public var length:int` | Number of elements. |
| `public var index:int` | Position of the match in the input; set on the arrays returned by RegExp.exec and String.match. |
| `public var input:String` | The searched string; set on the arrays returned by RegExp.exec. |

### Methods

#### constructor Array

```as
public function Array()
```

#### Array.push

```as
public function push(...args):int
```

Appends the values and returns the new length.

#### Array.pop

```as
public function pop():*
```

Removes and returns the last element (null when empty).

#### Array.shift

```as
public function shift():*
```

Removes and returns the first element (null when empty).

#### Array.unshift

```as
public function unshift(...args):int
```

Inserts the values at the start and returns the new length.

#### Array.reverse

```as
public function reverse():Array
```

Reverses the order of the elements in place and returns this array.

#### Array.join

```as
public function join(sep:String = ","):String
```

Joins the elements into a string, separated by `sep`.

#### Array.toString

```as
public function toString():String
```

#### Array.slice

```as
public function slice(startIndex:int = 0, endIndex:int = 16777215):Array
```

Returns a copy of the elements from `start` up to (not including) `end`.

#### Array.concat

```as
public function concat(...args):Array
```

Returns a new array with this array's elements followed by the arguments (arrays are flattened one level).

#### Array.splice

```as
public function splice(startIndex:int, deleteCount:int = 16777215, ...items):Array
```

Removes `deleteCount` elements at `startIndex`, inserts `items` there, and returns the removed elements.

#### Array.indexOf

```as
public function indexOf(item:*, from:int = 0):int
```

Index of the first element equal to `item` at or after `from`, or -1.

#### Array.lastIndexOf

```as
public function lastIndexOf(item:*, from:int = 2147483647):int
```

Index of the last element equal to `item`, or -1.

#### Array.forEach

```as
public function forEach(callback:Function, thisObject:* = null):void
```

Calls `callback(element, index, array)` for each element.

#### Array.map

```as
public function map(callback:Function, thisObject:* = null):Array
```

New array with the results of `callback(element, index, array)`.

#### Array.filter

```as
public function filter(callback:Function, thisObject:* = null):Array
```

New array with the elements for which `callback(element, index, array)` is true.

#### Array.some

```as
public function some(callback:Function, thisObject:* = null):Boolean
```

True when `callback` is true for at least one element.

#### Array.every

```as
public function every(callback:Function, thisObject:* = null):Boolean
```

True when `callback` is true for every element.

#### Array.sort

```as
public function sort(compareOrOptions:* = null):Array
```

Sorts in place. Pass a compare function `(a, b):Number` (negative when a goes first),
or a combination of the sort options.

**Returns** this array


#### Array.sortOn

```as
public function sortOn(fieldName:*, options:* = 0):Array
```

Sorts the elements by the value of one or more properties.

**Parameters**

- `fieldName` - a property name, or an array of names compared in order
- `options` - sort options (NUMERIC, DESCENDING, CASEINSENSITIVE)

#### Array.dispose

```as
public function dispose():void
```

## Boolean

```as
public final class Boolean
```

`true` or `false`. Boolean values are not objects; this class gives them their methods.

### Methods

#### Boolean.toString

```as
public function toString():String
```

#### Boolean.valueOf

```as
public function valueOf():Boolean
```

#### constructor Boolean

```as
public function Boolean()
```

## ByteArray

```as
public class ByteArray
```

A growable sequence of bytes with a read/write cursor. Reads and writes use the byte order in `endian`
(big endian unless changed, as in ActionScript 3); reading past the end throws an EOFError.

### Properties

| Member | Description |
|---|---|
| `public var position:int` | The cursor: the index of the next byte to read or write. |

### Methods

#### constructor ByteArray

```as
public function ByteArray()
```

#### ByteArray.length

```as
public function get length():int
```

Number of bytes. Growing fills with zeros; shrinking moves the cursor back if it was past the end.

#### ByteArray.length

```as
public function set length(n:int):void
```

#### ByteArray.bytesAvailable

```as
public function get bytesAvailable():int
```

Bytes between the cursor and the end.

#### ByteArray.endian

```as
public function get endian():String
```

"bigEndian" (the default) or "littleEndian".

#### ByteArray.endian

```as
public function set endian(v:String):void
```

#### ByteArray.pointer

```as
public function get pointer():int
```

Address of the bytes in linear memory, for natives and textures (valid until the array grows).

#### ByteArray.dispose

```as
public function dispose():void
```

#### ByteArray.clear

```as
public function clear():void
```

Empties the array and resets the cursor.

#### ByteArray.readByte

```as
public function readByte():int
```

#### ByteArray.readUnsignedByte

```as
public function readUnsignedByte():int
```

#### ByteArray.readBoolean

```as
public function readBoolean():Boolean
```

#### ByteArray.readUnsignedShort

```as
public function readUnsignedShort():int
```

#### ByteArray.readShort

```as
public function readShort():int
```

#### ByteArray.readInt

```as
public function readInt():int
```

#### ByteArray.readUnsignedInt

```as
public function readUnsignedInt():uint
```

#### ByteArray.readFixed

```as
public function readFixed():Number
```

A 16.16 fixed point number (Aseprite's FIXED).

#### ByteArray.readFloat

```as
public function readFloat():Number
```

#### ByteArray.readDouble

```as
public function readDouble():Number
```

#### ByteArray.readUTFBytes

```as
public function readUTFBytes(length:int):String
```

`length` bytes as text (UTF-8).

#### ByteArray.readUTF

```as
public function readUTF():String
```

A string with a 16 bit length in front.

#### ByteArray.readBytes

```as
public function readBytes(bytes:ByteArray, offset:int = 0, length:int = 0):void
```

Copies `length` bytes (all that remain when 0) into `bytes` at `offset`; the cursor of `bytes` is untouched.

#### ByteArray.writeByte

```as
public function writeByte(v:int):void
```

#### ByteArray.writeBoolean

```as
public function writeBoolean(v:Boolean):void
```

#### ByteArray.writeShort

```as
public function writeShort(v:int):void
```

#### ByteArray.writeInt

```as
public function writeInt(v:int):void
```

#### ByteArray.writeUnsignedInt

```as
public function writeUnsignedInt(v:uint):void
```

#### ByteArray.writeFloat

```as
public function writeFloat(v:Number):void
```

#### ByteArray.writeDouble

```as
public function writeDouble(v:Number):void
```

#### ByteArray.writeUTFBytes

```as
public function writeUTFBytes(s:String):void
```

The text as UTF-8, without a length.

#### ByteArray.writeUTF

```as
public function writeUTF(s:String):void
```

The text with a 16 bit length in front.

#### ByteArray.writeBytes

```as
public function writeBytes(bytes:ByteArray, offset:int = 0, length:int = 0):void
```

Appends `length` bytes (all when 0) of `bytes` starting at `offset`.

#### ByteArray.toString

```as
public function toString():String
```

The bytes as UTF-8 text.

#### ByteArray.compress

```as
public function compress():void
```

Replaces the contents with the zlib compressed form of themselves.

#### ByteArray.uncompress

```as
public function uncompress():void
```

Replaces the contents with the data decompressed from a zlib stream.

#### ByteArray.deflate

```as
public function deflate():void
```

Raw deflate, without the zlib header and checksum.

#### ByteArray.inflate

```as
public function inflate():void
```

Raw inflate, for data without the zlib header and checksum.

## Date

```as
public class Date
```

A point in time with millisecond precision (UTC milliseconds since 1970-01-01).
`new Date()` is now; `new Date(ms)`, `new Date("2024-03-05T10:00:00Z")` and
`new Date(year, month, day, hours, minutes, seconds, ms)` build other dates.

### Methods

#### constructor Date

```as
public function Date(...args)
```

#### Date.getTime

```as
public function getTime():Number
```

Milliseconds since 1970-01-01 00:00 UTC.

#### Date.setTime

```as
public function setTime(v:Number):Number
```

Sets the time value (milliseconds since the epoch).

#### Date.valueOf

```as
public function valueOf():Number
```

Same as getTime().

#### Date.time

```as
public function get time():Number
```

Milliseconds since the epoch.

#### Date.time

```as
public function set time(v:Number):void
```

#### Date.getFullYear

```as
public function getFullYear():Number
```

The year, in local time.

#### Date.getMonth

```as
public function getMonth():Number
```

The month (0-11), in local time.

#### Date.getDate

```as
public function getDate():Number
```

The day of the month (1-31), in local time.

#### Date.getDay

```as
public function getDay():Number
```

The day of the week (0 is Sunday), in local time.

#### Date.getHours

```as
public function getHours():Number
```

The hour (0-23), in local time.

#### Date.getMinutes

```as
public function getMinutes():Number
```

The minute (0-59), in local time.

#### Date.getSeconds

```as
public function getSeconds():Number
```

The second (0-59), in local time.

#### Date.getMilliseconds

```as
public function getMilliseconds():Number
```

The millisecond (0-999), in local time.

#### Date.getUTCFullYear

```as
public function getUTCFullYear():Number
```

The year, in UTC.

#### Date.getUTCMonth

```as
public function getUTCMonth():Number
```

The month (0-11), in UTC.

#### Date.getUTCDate

```as
public function getUTCDate():Number
```

The day of the month (1-31), in UTC.

#### Date.getUTCDay

```as
public function getUTCDay():Number
```

The day of the week (0 is Sunday), in UTC.

#### Date.getUTCHours

```as
public function getUTCHours():Number
```

The hour (0-23), in UTC.

#### Date.getUTCMinutes

```as
public function getUTCMinutes():Number
```

The minute (0-59), in UTC.

#### Date.getUTCSeconds

```as
public function getUTCSeconds():Number
```

The second (0-59), in UTC.

#### Date.getUTCMilliseconds

```as
public function getUTCMilliseconds():Number
```

The millisecond (0-999), in UTC.

#### Date.getTimezoneOffset

```as
public function getTimezoneOffset():Number
```

Minutes the local time is behind UTC (positive west of Greenwich).

#### Date.timezoneOffset

```as
public function get timezoneOffset():Number
```

Minutes the local time is behind UTC.

#### Date.setFullYear

```as
public function setFullYear(v:Number):Number
```

Sets the year in local time and returns the new time value.

#### Date.setMonth

```as
public function setMonth(v:Number):Number
```

Sets the month (0-11) in local time and returns the new time value.

#### Date.setDate

```as
public function setDate(v:Number):Number
```

Sets the day of the month (1-31) in local time and returns the new time value.

#### Date.setHours

```as
public function setHours(v:Number):Number
```

Sets the hour (0-23) in local time and returns the new time value.

#### Date.setMinutes

```as
public function setMinutes(v:Number):Number
```

Sets the minute (0-59) in local time and returns the new time value.

#### Date.setSeconds

```as
public function setSeconds(v:Number):Number
```

Sets the second (0-59) in local time and returns the new time value.

#### Date.setMilliseconds

```as
public function setMilliseconds(v:Number):Number
```

Sets the millisecond (0-999) in local time and returns the new time value.

#### Date.setUTCFullYear

```as
public function setUTCFullYear(v:Number):Number
```

Sets the year in UTC and returns the new time value.

#### Date.setUTCMonth

```as
public function setUTCMonth(v:Number):Number
```

Sets the month (0-11) in UTC and returns the new time value.

#### Date.setUTCDate

```as
public function setUTCDate(v:Number):Number
```

Sets the day of the month (1-31) in UTC and returns the new time value.

#### Date.setUTCHours

```as
public function setUTCHours(v:Number):Number
```

Sets the hour (0-23) in UTC and returns the new time value.

#### Date.setUTCMinutes

```as
public function setUTCMinutes(v:Number):Number
```

Sets the minute (0-59) in UTC and returns the new time value.

#### Date.setUTCSeconds

```as
public function setUTCSeconds(v:Number):Number
```

Sets the second (0-59) in UTC and returns the new time value.

#### Date.setUTCMilliseconds

```as
public function setUTCMilliseconds(v:Number):Number
```

Sets the millisecond (0-999) in UTC and returns the new time value.

#### Date.fullYear

```as
public function get fullYear():Number
```

The year, in local time.

#### Date.fullYear

```as
public function set fullYear(v:Number):void
```

#### Date.month

```as
public function get month():Number
```

The month (0-11), in local time.

#### Date.month

```as
public function set month(v:Number):void
```

#### Date.date

```as
public function get date():Number
```

The day of the month (1-31), in local time.

#### Date.date

```as
public function set date(v:Number):void
```

#### Date.day

```as
public function get day():Number
```

The day of the week (0 is Sunday), in local time.

#### Date.hours

```as
public function get hours():Number
```

The hour (0-23), in local time.

#### Date.hours

```as
public function set hours(v:Number):void
```

#### Date.minutes

```as
public function get minutes():Number
```

The minute (0-59), in local time.

#### Date.minutes

```as
public function set minutes(v:Number):void
```

#### Date.seconds

```as
public function get seconds():Number
```

The second (0-59), in local time.

#### Date.seconds

```as
public function set seconds(v:Number):void
```

#### Date.milliseconds

```as
public function get milliseconds():Number
```

The millisecond (0-999), in local time.

#### Date.milliseconds

```as
public function set milliseconds(v:Number):void
```

#### Date.toString

```as
public function toString():String
```

"Fri Oct 4 2024 12:30:00 GMT-0300"

#### Date.toDateString

```as
public function toDateString():String
```

"Fri Oct 4 2024"

#### Date.toTimeString

```as
public function toTimeString():String
```

"12:30:00"

#### Date.toUTCString

```as
public function toUTCString():String
```

"Fri, 04 Oct 2024 15:30:00 GMT"

#### Date.toISOString

```as
public function toISOString():String
```

"2024-10-04T15:30:00.000Z"

#### Date.now

```as
public static function now():Number
```

Current time in milliseconds.

#### Date.UTC

```as
public static function UTC(year:Number, month:Number, date:Number = 1, hours:Number = 0, minutes:Number = 0, seconds:Number = 0, ms:Number = 0):Number
```

Milliseconds for UTC fields (month is 0-11).

#### Date.parse

```as
public static function parse(s:String):Number
```

Parses "YYYY-MM-DD", "YYYY-MM-DDTHH:MM:SS(.mmm)(Z)"; NaN on failure.

## DefinitionError

```as
public class DefinitionError extends Error
```

A definition (a class or a function) could not be found or is invalid.

### Methods

#### constructor DefinitionError

```as
public function DefinitionError(message:String = "", id:int = 0)
```

## EOFError

```as
public class EOFError extends IOError
```

A read went past the end of the data.

### Methods

#### constructor EOFError

```as
public function EOFError(message:String = "", id:int = 0)
```

## Endian

```as
public class Endian
```

Byte order of the multi-byte reads and writes of a ByteArray.

### Properties

| Member | Description |
|---|---|
| `public static const BIG_ENDIAN:String = "bigEndian"` |  |
| `public static const LITTLE_ENDIAN:String = "littleEndian"` |  |

### Methods

#### constructor Endian

```as
public function Endian()
```

## Error

```as
public class Error
```

Base class of every runtime error. Throw an instance and catch it by type:
`try { ... } catch (e:RangeError) { trace(e.message); }`

### Properties

| Member | Description |
|---|---|
| `public var message:String` | Human readable description of the problem. |
| `public var name:String` | Name of the error class, used by toString(). |
| `public var errorID:int` | Optional numeric error code. |

### Methods

#### constructor Error

```as
public function Error(message:String = "", id:int = 0)
```

#### Error.getStackTrace

```as
public function getStackTrace():String
```

Stack trace text (not recorded yet: always null).

#### Error.toString

```as
public function toString():String
```

"name: message", or only the name when there is no message.

## EvalError

```as
public class EvalError extends Error
```

Misuse of eval().

### Methods

#### constructor EvalError

```as
public function EvalError(message:String = "", id:int = 0)
```

## Function

```as
public final class Function
```

A function value: a closure, or a method taken from an object. Call it directly: `f(1, 2)`.

### Methods

#### Function.apply

```as
public function apply(thisArg:* = null, argArray:* = null):*
```

Calls the function with the elements of `argArray` as arguments (at most 10).

#### Function.call

```as
public function call(thisArg:* = null, ...args):*
```

Calls the function with the given arguments. The closure keeps its own `this`.

#### constructor Function

```as
public function Function()
```

## IOError

```as
public class IOError extends Error
```

An input or output operation failed.

### Methods

#### constructor IOError

```as
public function IOError(message:String = "", id:int = 0)
```

## JSON

```as
public class JSON
```

JSON text conversion: JSON.stringify(value) and JSON.parse(text).

### Methods

#### JSON.stringify

```as
public static function stringify(value:*, replacer:* = null, space:* = null):String
```

Converts a value to JSON. `space` (a number of spaces or a string) pretty-prints. Instances of your classes become objects of their public fields.

#### JSON.parse

```as
public static function parse(text:String, reviver:Function = null):*
```

Parses JSON text into Objects, Arrays, Strings, Numbers, Booleans and null.

#### constructor JSON

```as
public function JSON()
```

## Math

```as
public class Math
```

Mathematical constants and functions.

### Properties

| Member | Description |
|---|---|
| `public static const PI:Number = 3.14159265358979` | The ratio of a circle's circumference to its diameter. |
| `public static const E:Number = 2.71828182845905` | Euler's number. |
| `public static const LN2:Number = 0.693147180559945` | Natural logarithm of 2. |
| `public static const LN10:Number = 2.30258509299405` | Natural logarithm of 10. |
| `public static const LOG2E:Number = 1.44269504088896` | Base-2 logarithm of E. |
| `public static const LOG10E:Number = 0.434294481903252` | Base-10 logarithm of E. |
| `public static const SQRT2:Number = 1.4142135623731` | Square root of 2. |
| `public static const SQRT1_2:Number = 0.707106781186548` | Square root of 1/2. |

### Methods

#### Math.abs

```as
public static native function abs(x:Number):Number
```

Absolute value.

#### Math.sqrt

```as
public static native function sqrt(x:Number):Number
```

Square root.

#### Math.floor

```as
public static native function floor(x:Number):Number
```

Largest integer not greater than x.

#### Math.ceil

```as
public static native function ceil(x:Number):Number
```

Smallest integer not less than x.

#### Math.round

```as
public static native function round(x:Number):Number
```

Nearest integer (halves round up).

#### Math.sin

```as
public static native function sin(x:Number):Number
```

Sine of an angle in radians.

#### Math.cos

```as
public static native function cos(x:Number):Number
```

Cosine of an angle in radians.

#### Math.tan

```as
public static native function tan(x:Number):Number
```

Tangent of an angle in radians.

#### Math.asin

```as
public static native function asin(x:Number):Number
```

Arc sine, in radians.

#### Math.acos

```as
public static native function acos(x:Number):Number
```

Arc cosine, in radians.

#### Math.atan

```as
public static native function atan(x:Number):Number
```

Arc tangent, in radians.

#### Math.exp

```as
public static native function exp(x:Number):Number
```

E raised to the power x.

#### Math.log

```as
public static native function log(x:Number):Number
```

Natural logarithm.

#### Math.pow

```as
public static native function pow(x:Number, y:Number):Number
```

`x` raised to the power `y`.

#### Math.atan2

```as
public static native function atan2(y:Number, x:Number):Number
```

Angle in radians of the point (x, y), measured from the positive x axis.

#### Math.max

```as
public static function max(a:Number = ..., b:Number = ..., ...rest):Number
```

Largest of the arguments (-Infinity when there are none).

#### Math.min

```as
public static function min(a:Number = Infinity, b:Number = Infinity, ...rest):Number
```

Smallest of the arguments (Infinity when there are none).

#### Math.random

```as
public static native function random():Number
```

Pseudo-random number in [0, 1).

#### constructor Math

```as
public function Math()
```

## Number

```as
public final class Number
```

64-bit floating point number. Number values are not objects, so this class cannot be
instantiated; it gives the methods of `(12).toString()` and the constants `Number.MAX_VALUE`...

### Properties

| Member | Description |
|---|---|
| `public static const MAX_VALUE:Number = 1.79769313486232e+308` | The largest finite number. |
| `public static const MIN_VALUE:Number = 4.94065645841247e-324` | The smallest positive number. |
| `public static const NaN:Number = ...` | Not a number. |
| `public static const POSITIVE_INFINITY:Number = ...` | Positive infinity. |
| `public static const NEGATIVE_INFINITY:Number = ...` | Negative infinity. |

### Methods

#### Number.toFixed

```as
public function toFixed(digits:Number = 0):String
```

The number with `digits` digits after the decimal point.

#### Number.toPrecision

```as
public function toPrecision(digits:Number = 1):String
```

The number with `digits` significant digits.

#### Number.toExponential

```as
public function toExponential(digits:Number = 6):String
```

The number in exponent notation with `digits` digits after the point.

#### Number.toString

```as
public function toString(radix:Number = 10):String
```

Text in the given radix (2 to 36); the fraction is dropped for radixes other than 10.

#### Number.valueOf

```as
public function valueOf():Number
```

#### constructor Number

```as
public function Number()
```

## Object

```as
public dynamic class Object
```

The root of every class. Instances can also carry properties added at run time
(`o.name = value`, `o["name"]`), which is what `{}` literals and `new Object()` use.

### Properties

| Member | Description |
|---|---|
| `public var __dyn:PropertyBag` | The properties added at run time. |

### Methods

#### Object.toString

```as
public function toString():String
```

"[object ClassName]"; classes override it.

#### Object.hasOwnProperty

```as
public function hasOwnProperty(name:*):Boolean
```

True when the object has its own property called `name`.

#### Object.valueOf

```as
public function valueOf():Object
```

The object itself.

#### constructor Object

```as
public function Object()
```

## RangeError

```as
public class RangeError extends Error
```

An index or value is outside the accepted range.

### Methods

#### constructor RangeError

```as
public function RangeError(message:String = "", id:int = 0)
```

## ReferenceError

```as
public class ReferenceError extends Error
```

A reference to an undefined property or variable.

### Methods

#### constructor ReferenceError

```as
public function ReferenceError(message:String = "", id:int = 0)
```

## RegExp

```as
public class RegExp
```

Regular expression with the AS3/JavaScript syntax: alternation, groups
(capturing, `(?:...)`, lookahead `(?=...)` / `(?!...)`), classes, the
shorthand classes, anchors, `\b`, back-references and the greedy/lazy
quantifiers `* + ? {n,m}`. Flags: g (global), i, m (multiline), s (dotall), x.
Text is matched byte by byte.

### Properties

| Member | Description |
|---|---|
| `public var source:String` | The pattern text. |
| `public var global:Boolean` |  |
| `public var ignoreCase:Boolean` |  |
| `public var multiline:Boolean` |  |
| `public var dotall:Boolean` |  |
| `public var extended:Boolean` |  |
| `public var lastIndex:int` | Where the next global search starts. |

### Methods

#### constructor RegExp

```as
public function RegExp(pattern:*, flags:String = "")
```

#### RegExp.flagString

```as
public function flagString():String
```

#### RegExp.toString

```as
public function toString():String
```

#### RegExp.test

```as
public function test(str:String):Boolean
```

True when the pattern matches somewhere in `str`.

#### RegExp.exec

```as
public function exec(str:String):Array
```

Finds the next match. Returns an array of the match and its groups with
`index` and `input` set, or null. A global expression continues from lastIndex.

## SecurityError

```as
public class SecurityError extends Error
```

A security violation.

### Methods

#### constructor SecurityError

```as
public function SecurityError(message:String = "", id:int = 0)
```

## String

```as
public final class String
```

Text: a sequence of characters stored as UTF-8 bytes. String values are not objects, so this class
cannot be instantiated; it gives the methods that `"text".method()` calls and the static functions.

### Methods

#### String.length

```as
public function get length():int
```

Number of characters (bytes: strings are UTF-8).

#### String.charAt

```as
public function charAt(index:int = 0):String
```

The character at `index` as a string, or "" when out of range.

#### String.charCodeAt

```as
public function charCodeAt(index:int = 0):int
```

The code of the character at `index`.

#### String.substr

```as
public function substr(start:int = 0, len:int = 2147483647):String
```

Substring of `len` characters starting at `start`.

#### String.substring

```as
public function substring(start:int = 0, end:int = 2147483647):String
```

Substring from `start` up to (not including) `end`.

#### String.toUpperCase

```as
public function toUpperCase():String
```

Upper-case copy.

#### String.toLowerCase

```as
public function toLowerCase():String
```

Lower-case copy.

#### String.trim

```as
public function trim():String
```

Copy without leading and trailing white space.

#### String.fromCode

```as
public static function fromCode(code:Number):String
```

The one-character string for a character code.

#### String.fromByte

```as
public static function fromByte(code:Number):String
```

A string holding the single raw byte `code` (for decoding UTF-8 byte by byte).

#### String.toLocaleUpperCase

```as
public function toLocaleUpperCase():String
```

#### String.toLocaleLowerCase

```as
public function toLocaleLowerCase():String
```

#### String.toString

```as
public function toString():String
```

#### String.valueOf

```as
public function valueOf():String
```

#### String.fromCharCode

```as
public static function fromCharCode(...codes):String
```

String made of the given character codes (String.fromCharCode).

#### String.indexOf

```as
public function indexOf(sub:String, from:int = 0):int
```

Index of the first occurrence of `sub` at or after `from`, or -1.

#### String.slice

```as
public function slice(start:int = 0, end:int = 2147483647):String
```

The substring of `s` from `start` up to (not including) `end`; negative indices count from the end.

#### String.lastIndexOf

```as
public function lastIndexOf(sub:String, from:int = 2147483647):int
```

Index of the last occurrence of `sub`, searching backwards from `from`, or -1.

#### String.split

```as
public function split(sep:* = null, limit:int = 2147483647):Array
```

Splits around `sep` (a String or RegExp); an empty separator gives one item per character.

#### String.replace

```as
public function replace(pattern:*, repl:* = ""):String
```

Replaces the first match of `pattern` (every match for a global RegExp) with `repl` (a String template or a function).

#### String.search

```as
public function search(pattern:*):int
```

Index of the first match of `pattern` (a String or RegExp), or -1.

#### String.match

```as
public function match(pattern:*):Array
```

The match (non-global) or all matches (global) of `pattern`, or null.

#### String.concat

```as
public function concat(a:* = null, b:* = null, c:* = null):String
```

`s` followed by up to three more strings.

#### String.localeCompare

```as
public function localeCompare(b:String):int
```

Negative, zero or positive according to the order of `a` and `b`.

#### constructor String

```as
public function String()
```

## SyntaxError

```as
public class SyntaxError extends Error
```

Text that cannot be parsed.

### Methods

#### constructor SyntaxError

```as
public function SyntaxError(message:String = "", id:int = 0)
```

## TypeError

```as
public class TypeError extends Error
```

A value is not of the expected type, or a null reference was used.

### Methods

#### constructor TypeError

```as
public function TypeError(message:String = "", id:int = 0)
```

## URIError

```as
public class URIError extends Error
```

A malformed URI.

### Methods

#### constructor URIError

```as
public function URIError(message:String = "", id:int = 0)
```

## UninitializedError

```as
public class UninitializedError extends Error
```

A variable was used before it was given a value.

### Methods

#### constructor UninitializedError

```as
public function UninitializedError(message:String = "", id:int = 0)
```

## UnsupportedError

```as
public class UnsupportedError extends Error
```

An operation is not supported by this object.

### Methods

#### constructor UnsupportedError

```as
public function UnsupportedError(message:String = "", id:int = 0)
```

## Vector

```as
public class Vector<T>
```

Typed, dense list: `Vector.<int>`, `Vector.<String>`, ... Unlike Array it is
strict about the element type and throws RangeError for a bad index.

### Properties

| Member | Description |
|---|---|
| `public var length:int` | Number of elements. |
| `public var fixed:Boolean` | When true the length cannot change. |

### Methods

#### constructor Vector

```as
public function Vector(length:int = 0, fixed:Boolean = false)
```

#### Vector.push

```as
public function push(...args):int
```

Appends the values and returns the new length.

#### Vector.pop

```as
public function pop():T
```

Removes and returns the last element.

#### Vector.shift

```as
public function shift():T
```

Removes and returns the first element.

#### Vector.unshift

```as
public function unshift(...args):int
```

Inserts the values at the start and returns the new length.

#### Vector.insertAt

```as
public function insertAt(index:int, value:T):void
```

Inserts `value` at `index`.

#### Vector.removeAt

```as
public function removeAt(index:int):T
```

Removes and returns the element at `index`.

#### Vector.reverse

```as
public function reverse():Vector.<T>
```

Reverses the order in place and returns this vector.

#### Vector.join

```as
public function join(sep:String = ","):String
```

Joins the elements into a string.

#### Vector.toString

```as
public function toString():String
```

#### Vector.indexOf

```as
public function indexOf(item:T, from:int = 0):int
```

Index of the first element equal to `item`, or -1.

#### Vector.lastIndexOf

```as
public function lastIndexOf(item:T, from:int = 2147483647):int
```

Index of the last element equal to `item`, or -1.

#### Vector.slice

```as
public function slice(startIndex:int = 0, endIndex:int = 16777215):Vector.<T>
```

Copy of the elements from `start` up to (not including) `end`.

#### Vector.concat

```as
public function concat(...args):Vector.<T>
```

New vector with this vector's elements followed by those of the arguments.

#### Vector.forEach

```as
public function forEach(callback:Function, thisObject:* = null):void
```

Calls `callback(element, index, vector)` for each element.

#### Vector.map

```as
public function map(callback:Function, thisObject:* = null):Vector.<T>
```

New vector with the results of `callback(element, index, vector)`.

#### Vector.filter

```as
public function filter(callback:Function, thisObject:* = null):Vector.<T>
```

New vector with the elements for which `callback` is true.

#### Vector.some

```as
public function some(callback:Function, thisObject:* = null):Boolean
```

True when `callback` is true for at least one element.

#### Vector.every

```as
public function every(callback:Function, thisObject:* = null):Boolean
```

True when `callback` is true for every element.

#### Vector.sort

```as
public function sort(compare:Function):Vector.<T>
```

Sorts in place with `compare(a, b):Number` and returns this vector.

#### Vector.dispose

```as
public function dispose():void
```

## VerifyError

```as
public class VerifyError extends Error
```

Invalid bytecode.

### Methods

#### constructor VerifyError

```as
public function VerifyError(message:String = "", id:int = 0)
```

## WeakRef

```as
public final class WeakRef
```

A reference that does not keep its target alive. `target` gives the object back while somebody else
still holds it and null once it has been freed. Use it for the back-pointer of a parent/child pair:
reference cycles are not collected, a weak link is what breaks them.

### Methods

#### constructor WeakRef

```as
public function WeakRef(target:Object)
```

#### WeakRef.target

```as
public function get target():Object
```

The object, or null when it is gone.

#### WeakRef.dispose

```as
public function dispose():void
```

## int

```as
public final class int
```

Constants of the 32-bit signed integer type.

### Properties

| Member | Description |
|---|---|
| `public static const MAX_VALUE:int = 2147483647` |  |
| `public static const MIN_VALUE:int = -2147483648` |  |

### Methods

#### constructor int

```as
public function int()
```

## uint

```as
public final class uint
```

Constants of the 32-bit unsigned integer type.

### Properties

| Member | Description |
|---|---|
| `public static const MAX_VALUE:uint = 4294967295` |  |
| `public static const MIN_VALUE:uint = 0` |  |

### Methods

#### constructor uint

```as
public function uint()
```

## clearInterval()

```as
public function clearInterval(id:uint):void
```

Cancels a setInterval().

## clearTimeout()

```as
public function clearTimeout(id:uint):void
```

Cancels a setTimeout().

## decodeURI()

```as
public function decodeURI(s:String):String
```

Reverses encodeURI (reserved characters stay escaped).

## decodeURIComponent()

```as
public function decodeURIComponent(s:String):String
```

Reverses encodeURIComponent.

## encodeURI()

```as
public function encodeURI(s:String):String
```

Escapes a whole URI: like encodeURIComponent but keeps ; / ? : @ & = + $ , #.

## encodeURIComponent()

```as
public function encodeURIComponent(s:String):String
```

Escapes every character except letters, digits and - _ . ! ~ * ' ( ).

## escape()

```as
public function escape(s:String):String
```

Legacy escaping: everything but letters, digits and @ * _ + - . / becomes %XX.

## getTimer()

```as
public native function getTimer():int
```

Milliseconds elapsed since the program started.

## isFinite()

```as
public function isFinite(n:Number):Boolean
```

True when `n` is neither NaN nor infinite.

## isNaN()

```as
public function isNaN(n:Number):Boolean
```

True when `n` is NaN.

## print()

```as
public function print(...args):void
```

Same as trace().

## setInterval()

```as
public function setInterval(closure:Function, delay:Number, ...args):uint
```

Calls `closure(args)` every `delay` milliseconds until clearInterval(); returns the id.

## setTimeout()

```as
public function setTimeout(closure:Function, delay:Number, ...args):uint
```

Calls `closure(args)` once after `delay` milliseconds; returns an id for clearTimeout().

## trace()

```as
public function trace(...args):void
```

Prints the values separated by spaces, followed by a newline.

## unescape()

```as
public function unescape(s:String):String
```

Reverses escape.

## weakClear()

```as
public function weakClear(target:int):void
```

Called when `target` is freed: every weak reference to it becomes null.

