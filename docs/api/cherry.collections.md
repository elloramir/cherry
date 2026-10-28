---
title: cherry.collections
parent: API Reference
nav_order: 3
---

# package `cherry.collections`

| Name | Kind | Summary |
|---|---|---|
| [Dictionary](#dictionary) | class | Hash map from any key to any value. |
| [List](#list) | class | Growable list of values of type T, built on Vector. |

## Dictionary

```as
public class Dictionary
```

Hash map from any key to any value. Keys are compared by value (numbers and strings by content, objects by reference).

### Properties

| Member | Description |
|---|---|
| `public var count:int` | Number of entries. |

### Methods

#### constructor Dictionary

```as
public function Dictionary()
```

#### Dictionary.set

```as
public function set(key:*, value:*):void
```

Stores `value` under `key`, replacing an existing entry.

#### Dictionary.get

```as
public function get(key:*):*
```

The value stored under `key`, or null.

#### Dictionary.has

```as
public function has(key:*):Boolean
```

True when `key` is present.

#### Dictionary.remove

```as
public function remove(key:*):void
```

Removes the entry for `key` (does nothing when absent).

#### Dictionary.keyAt

```as
public function keyAt(i:int):*
```

The i-th key, in insertion order (changes after remove).

#### Dictionary.valueAt

```as
public function valueAt(i:int):*
```

The i-th value, in the order of keyAt().

#### Dictionary.dispose

```as
public function dispose():void
```

Releases the memory held by the dictionary.

## List

```as
public class List<T>
```

Growable list of values of type T, built on Vector.

### Methods

#### constructor List

```as
public function List()
```

#### List.add

```as
public function add(value:T):void
```

Appends a value.

#### List.count

```as
public function get count():int
```

Number of elements.

#### List.get

```as
public function get(index:int):T
```

The element at `index`.

#### List.set

```as
public function set(index:int, value:T):void
```

Replaces the element at `index`.

#### List.clear

```as
public function clear():void
```

Removes every element.

#### List.removeAt

```as
public function removeAt(index:int):void
```

Removes the element at `index`, shifting the following ones down.

#### List.indexOf

```as
public function indexOf(value:T):int
```

Index of the first element equal to `value`, or -1.

#### List.dispose

```as
public function dispose():void
```

Releases the memory held by the list.

