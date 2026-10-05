---
title: cherry
parent: API Reference
nav_order: 1
---

# package `cherry`

| Name | Kind | Summary |
|---|---|---|
| [ArgumentError](#argumenterror) | class | An argument had an invalid value. |
| [Date](#date) | class | A point in time with millisecond precision (UTC milliseconds since 1970-01-01). |
| [Error](#error) | class | Base class of every runtime error. |
| [EvalError](#evalerror) | class | Misuse of eval(). |
| [JSON](#json) | class | JSON text conversion: JSON.stringify(value) and JSON.parse(text). |
| [Math](#math) | class | Mathematical constants and functions. |
| [Object](#object) | class | Dynamic object: a bag of named properties, created by `{}` literals and `new Object()`. |
| [RangeError](#rangeerror) | class | An index or value is outside the accepted range. |
| [ReferenceError](#referenceerror) | class | A reference to an undefined property or variable. |
| [RegExp](#regexp) | class | Regular expression with the AS3/JavaScript syntax: alternation, groups (capturing, `(?:...)`, lookahead `(?=...)` / `(?!...)`), classes, the shorthand classes, anchors, `\b`, back-references and the greedy/lazy quantifiers `* + ? {n,m}`. |
| [RxNode](#rxnode) | class | One element of a compiled regular expression (internal to RegExp). |
| [SecurityError](#securityerror) | class | A security violation. |
| [SyntaxError](#syntaxerror) | class | Text that cannot be parsed. |
| [TypeError](#typeerror) | class | A value is not of the expected type, or a null reference was used. |
| [URIError](#urierror) | class | A malformed URI. |
| [UnsupportedError](#unsupportederror) | class | An operation is not supported by this object. |
| [VerifyError](#verifyerror) | class | Invalid bytecode. |
| [getTimer](#gettimer) | function | Milliseconds elapsed since the program started. |
| [isFinite](#isfinite) | function | True when `n` is neither NaN nor infinite. |
| [isNaN](#isnan) | function | NaN and Infinity are built into the compiler (no package-level constants yet). |
| [print](#print) | function | Same as trace(). |
| [trace](#trace) | function | Prints the values separated by spaces, followed by a newline. |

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

---- accessors ----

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

---- statics ----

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

## Object

```as
public class Object
```

Dynamic object: a bag of named properties, created by `{}` literals and `new Object()`.

### Methods

#### constructor Object

```as
public function Object()
```

Creates an empty object.

#### Object.hasKey

```as
public function hasKey(key:String):Boolean
```

True when the property exists.

#### Object.hasOwnProperty

```as
public function hasOwnProperty(key:String):Boolean
```

True when the property exists.

#### Object.dispose

```as
public function dispose():void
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

---- public API ----

True when the pattern matches somewhere in `str`.

#### RegExp.exec

```as
public function exec(str:String):Array
```

Finds the next match. Returns an array of the match and its groups with
`index` and `input` set, or null. A global expression continues from lastIndex.

## RxNode

```as
public class RxNode
```

One element of a compiled regular expression (internal to RegExp).

### Properties

| Member | Description |
|---|---|
| `public static const CHAR:int = 0` |  |
| `public static const ANY:int = 1` |  |
| `public static const CLASS:int = 2` |  |
| `public static const BOL:int = 3` |  |
| `public static const EOL:int = 4` |  |
| `public static const WORDB:int = 5` |  |
| `public static const NWORDB:int = 6` |  |
| `public static const GROUP:int = 7` |  |
| `public static const GROUPEND:int = 8` |  |
| `public static const BACKREF:int = 9` |  |
| `public static const LOOP:int = 10` |  |
| `public static const LOOPEND:int = 11` |  |
| `public static const LOOK:int = 12` |  |
| `public static const LOOKEND:int = 13` |  |
| `public static const SLOOP:int = 14` |  |
| `public var type:int` |  |
| `public var ch:int` |  |
| `public var ranges:Array` |  |
| `public var neg:Boolean` |  |
| `public var min:int` |  |
| `public var max:int` |  |
| `public var greedy:Boolean` |  |
| `public var alts:Array` |  |
| `public var idx:int` |  |
| `public var atom:RxNode` |  |
| `public var bodySeq:Array` |  |
| `public var body:RxNode` |  |
| `public var next:RxNode` |  |
| `public var owner:RxNode` |  |

### Methods

#### constructor RxNode

```as
public function RxNode(t:int)
```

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

NaN and Infinity are built into the compiler (no package-level constants yet).

True when `n` is NaN.

## print()

```as
public function print(...args):void
```

Same as trace().

## trace()

```as
public function trace(...args):void
```

Prints the values separated by spaces, followed by a newline.

## String methods

#### string.indexOf

```as
public function indexOf(sub:String, from:int = 0):int
```

Index of the first occurrence of `sub` at or after `from`, or -1.

#### string.slice

```as
public function slice(start:int = 0, end:int = 2147483647):String
```

The substring of `s` from `start` up to (not including) `end`; negative indices count from the end.

#### string.lastIndexOf

```as
public function lastIndexOf(sub:String, from:int = 2147483647):int
```

Index of the last occurrence of `sub`, searching backwards from `from`, or -1.

#### string.split

```as
public function split(sep:* = null, limit:int = 2147483647):Array
```

Splits around `sep` (a String or RegExp); an empty separator gives one item per character.

#### string.replace

```as
public function replace(pattern:*, repl:* = ""):String
```

Replaces the first match of `pattern` (every match for a global RegExp) with `repl` (a String template or a function).

#### string.search

```as
public function search(pattern:*):int
```

Index of the first match of `pattern` (a String or RegExp), or -1.

#### string.match

```as
public function match(pattern:*):Array
```

The match (non-global) or all matches (global) of `pattern`, or null.

#### string.concat

```as
public function concat(a:* = null, b:* = null, c:* = null):String
```

`s` followed by up to three more strings.

#### string.localeCompare

```as
public function localeCompare(b:String):int
```

Negative, zero or positive according to the order of `a` and `b`.

#### string.toString

```as
public function toString():String
```

#### string.valueOf

```as
public function valueOf():String
```

#### String.fromCharCode

```as
public static function fromCharCode(...codes):String
```

String made of the given UTF-16 character codes (String.fromCharCode).

## Number methods

#### number.toString

```as
public function toString(radix:Number = 10):String
```

Text of `n` in the given radix (2 to 36); fractions are dropped for radix other than 10.

#### number.valueOf

```as
public function valueOf():Number
```

