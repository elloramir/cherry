---
title: cherry.fs
parent: API Reference
nav_order: 3
---

# package `cherry.fs`

| Name | Kind | Summary |
|---|---|---|
| [FS](#fs) | class | File system operations on paths. |
| [File](#file) | class | An object-style handle on a path, in the manner of ActionScript's File. |
| [FileMode](#filemode) | class | How a FileStream opens a file. |
| [FileStream](#filestream) | class | Sequential and random access to an open file: the reads and writes of ByteArray, applied to a file with a cursor. |
| [Path](#path) | class | Operations on path strings. |

## FS

```as
public class FS
```

File system operations on paths. Queries (`exists`, `isFile`, ...) answer false or -1 instead of
failing; everything else throws an IOError that names the path and the reason.

### Methods

#### FS.exists

```as
public static function exists(path:String):Boolean
```

True when something exists at `path` (a file, a directory, ...).

#### FS.isFile

```as
public static function isFile(path:String):Boolean
```

True for a regular file.

#### FS.isDirectory

```as
public static function isDirectory(path:String):Boolean
```

True for a directory.

#### FS.size

```as
public static function size(path:String):Number
```

Size in bytes, or -1 when the path does not exist.

#### FS.modified

```as
public static function modified(path:String):Number
```

Last modification time in milliseconds since 1970, or -1.

#### FS.readText

```as
public static function readText(path:String):String
```

The whole file as text (UTF-8).

#### FS.readLines

```as
public static function readLines(path:String):Array
```

The lines of a text file, without the line breaks ("\r\n" is understood).

#### FS.readBytes

```as
public static function readBytes(path:String):ByteArray
```

The whole file as bytes, with the cursor at the start.

#### FS.writeText

```as
public static function writeText(path:String, text:String):void
```

Creates or replaces the file with `text`.

#### FS.appendText

```as
public static function appendText(path:String, text:String):void
```

Adds `text` at the end of the file, creating it when needed.

#### FS.writeBytes

```as
public static function writeBytes(path:String, bytes:ByteArray):void
```

Creates or replaces the file with the bytes.

#### FS.appendBytes

```as
public static function appendBytes(path:String, bytes:ByteArray):void
```

Adds the bytes at the end of the file, creating it when needed.

#### FS.mkdir

```as
public static function mkdir(path:String, parents:Boolean = true):void
```

Creates a directory; with `parents` the missing directories above it are created too.

#### FS.remove

```as
public static function remove(path:String):void
```

Deletes a file or an empty directory.

#### FS.removeAll

```as
public static function removeAll(path:String):void
```

Deletes a file, or a directory with everything inside it. Missing paths are ignored.

#### FS.rename

```as
public static function rename(from:String, to:String):void
```

Renames or moves a file or directory (on the same disk).

#### FS.copy

```as
public static function copy(from:String, to:String, overwrite:Boolean = true):void
```

Copies a file; `overwrite` false refuses to replace an existing target.

#### FS.move

```as
public static function move(from:String, to:String, overwrite:Boolean = true):void
```

Moves a file, copying it when a plain rename is not possible.

#### FS.list

```as
public static function list(path:String):Array
```

The names of the entries of a directory, sorted.

#### FS.find

```as
public static function find(path:String, filter:Function = null, recursive:Boolean = true):Array
```

The paths under `path` (each starts with `path`) for which `filter` returns true; all of them when
`filter` is null. The filter gets the path and a flag that is true for directories.

#### FS.touch

```as
public static function touch(path:String, ms:Number = -1):void
```

Sets the modification time (milliseconds since 1970); creates an empty file when the path is missing and `ms` is negative.

#### FS.cwd

```as
public static function get cwd():String
```

The current working directory.

#### FS.chdir

```as
public static function chdir(path:String):void
```

Changes the working directory.

#### FS.absolute

```as
public static function absolute(path:String):String
```

The absolute path of an existing file or directory, with links resolved.

#### FS.home

```as
public static function get home():String
```

The home directory of the user.

#### FS.temp

```as
public static function get temp():String
```

The directory for temporary files.

#### FS.dataDir

```as
public static function get dataDir():String
```

The directory for the data of applications (saves, caches that matter).

#### FS.configDir

```as
public static function get configDir():String
```

The directory for configuration files.

#### FS.cacheDir

```as
public static function get cacheDir():String
```

The directory for data that can be recreated.

#### FS.executableDir

```as
public static function get executableDir():String
```

The directory that holds the running program.

#### FS.tempPath

```as
public static function tempPath(prefix:String = "cherry", ext:String = ""):String
```

A path in the temporary directory that does not exist yet (the file is not created).

#### constructor FS

```as
public function FS()
```

## File

```as
public class File
```

An object-style handle on a path, in the manner of ActionScript's File.

### Properties

| Member | Description |
|---|---|
| `public var path:String` | The path this object stands for. |

### Methods

#### constructor File

```as
public function File(path:String = ".")
```

#### File.userDirectory

```as
public static function get userDirectory():File
```

The home directory of the user.

#### File.temporaryDirectory

```as
public static function get temporaryDirectory():File
```

The directory for temporary files.

#### File.dataDirectory

```as
public static function get dataDirectory():File
```

The directory for the saved data of applications.

#### File.configDirectory

```as
public static function get configDirectory():File
```

The directory for configuration files.

#### File.applicationDirectory

```as
public static function get applicationDirectory():File
```

The directory that holds the running program.

#### File.workingDirectory

```as
public static function get workingDirectory():File
```

The current working directory.

#### File.name

```as
public function get name():String
```

The last component of the path.

#### File.extension

```as
public function get extension():String
```

The extension without the dot ("" when there is none).

#### File.stem

```as
public function get stem():String
```

The name without the extension.

#### File.parent

```as
public function get parent():File
```

The directory that holds this one.

#### File.exists

```as
public function get exists():Boolean
```

#### File.isFile

```as
public function get isFile():Boolean
```

#### File.isDirectory

```as
public function get isDirectory():Boolean
```

#### File.isAbsolute

```as
public function get isAbsolute():Boolean
```

#### File.size

```as
public function get size():Number
```

Size in bytes (-1 when missing).

#### File.modificationDate

```as
public function get modificationDate():Date
```

The time of the last change, or null when the path does not exist.

#### File.resolvePath

```as
public function resolvePath(child:String):File
```

The file `child` below this directory.

#### File.canonicalize

```as
public function canonicalize():void
```

This path made absolute and free of links; the path must exist.

#### File.createDirectory

```as
public function createDirectory():void
```

Creates the directory and the ones above it.

#### File.deleteFile

```as
public function deleteFile():void
```

Deletes the file.

#### File.deleteDirectory

```as
public function deleteDirectory(deleteContents:Boolean = false):void
```

Deletes the directory; with `deleteContents` everything inside it goes too.

#### File.copyTo

```as
public function copyTo(destination:File, overwrite:Boolean = false):void
```

#### File.moveTo

```as
public function moveTo(destination:File, overwrite:Boolean = false):void
```

#### File.getDirectoryListing

```as
public function getDirectoryListing():Array
```

The entries of this directory as File objects, sorted by name.

#### File.listNames

```as
public function listNames():Array
```

The names of the entries of this directory.

#### File.readText

```as
public function readText():String
```

#### File.readLines

```as
public function readLines():Array
```

#### File.readBytes

```as
public function readBytes():ByteArray
```

#### File.writeText

```as
public function writeText(text:String):void
```

#### File.appendText

```as
public function appendText(text:String):void
```

#### File.writeBytes

```as
public function writeBytes(bytes:ByteArray):void
```

#### File.toString

```as
public function toString():String
```

## FileMode

```as
public class FileMode
```

How a FileStream opens a file.

### Properties

| Member | Description |
|---|---|
| `public static const READ:String = "read"` | Read an existing file. |
| `public static const WRITE:String = "write"` | Create the file, or empty it, and write. |
| `public static const APPEND:String = "append"` | Write at the end of the file, creating it when needed. |
| `public static const UPDATE:String = "update"` | Read and write an existing file, or create it. |

### Methods

#### constructor FileMode

```as
public function FileMode()
```

## FileStream

```as
public class FileStream
```

Sequential and random access to an open file: the reads and writes of ByteArray, applied to a file with a
cursor. Close the stream when done (it is closed when it is freed).

### Methods

#### FileStream.endian

```as
public function get endian():String
```

Byte order of the multi-byte reads and writes ("bigEndian" unless changed).

#### FileStream.endian

```as
public function set endian(v:String):void
```

#### constructor FileStream

```as
public function FileStream()
```

#### FileStream.open

```as
public function open(file:*, mode:String = "read"):void
```

Opens `file` (a File or a path) in one of the FileMode modes.

#### FileStream.isOpen

```as
public function get isOpen():Boolean
```

True while a file is open.

#### FileStream.position

```as
public function get position():Number
```

The cursor, as a byte offset from the start.

#### FileStream.position

```as
public function set position(p:Number):void
```

#### FileStream.length

```as
public function get length():Number
```

Size of the file in bytes.

#### FileStream.bytesAvailable

```as
public function get bytesAvailable():Number
```

Bytes between the cursor and the end of the file.

#### FileStream.readByte

```as
public function readByte():int
```

#### FileStream.readUnsignedByte

```as
public function readUnsignedByte():int
```

#### FileStream.readBoolean

```as
public function readBoolean():Boolean
```

#### FileStream.readShort

```as
public function readShort():int
```

#### FileStream.readUnsignedShort

```as
public function readUnsignedShort():int
```

#### FileStream.readInt

```as
public function readInt():int
```

#### FileStream.readUnsignedInt

```as
public function readUnsignedInt():uint
```

#### FileStream.readFloat

```as
public function readFloat():Number
```

#### FileStream.readDouble

```as
public function readDouble():Number
```

#### FileStream.readUTFBytes

```as
public function readUTFBytes(length:int):String
```

#### FileStream.readUTF

```as
public function readUTF():String
```

#### FileStream.readBytes

```as
public function readBytes(bytes:ByteArray, offset:int = 0, length:int = 0):void
```

Reads `length` bytes (all that remain when 0) into `bytes` at `offset`.

#### FileStream.readText

```as
public function readText():String
```

Everything from the cursor to the end, as text.

#### FileStream.writeByte

```as
public function writeByte(v:int):void
```

#### FileStream.writeBoolean

```as
public function writeBoolean(v:Boolean):void
```

#### FileStream.writeShort

```as
public function writeShort(v:int):void
```

#### FileStream.writeInt

```as
public function writeInt(v:int):void
```

#### FileStream.writeUnsignedInt

```as
public function writeUnsignedInt(v:uint):void
```

#### FileStream.writeFloat

```as
public function writeFloat(v:Number):void
```

#### FileStream.writeDouble

```as
public function writeDouble(v:Number):void
```

#### FileStream.writeUTFBytes

```as
public function writeUTFBytes(s:String):void
```

#### FileStream.writeUTF

```as
public function writeUTF(s:String):void
```

#### FileStream.writeBytes

```as
public function writeBytes(bytes:ByteArray, offset:int = 0, length:int = 0):void
```

Writes `length` bytes (all when 0) of `bytes` starting at `offset`.

#### FileStream.flush

```as
public function flush():void
```

Pushes buffered data to the disk.

#### FileStream.close

```as
public function close():void
```

Closes the file.

#### FileStream.dispose

```as
public function dispose():void
```

## Path

```as
public class Path
```

Operations on path strings. Paths use "/" as separator; nothing here touches the disk.

### Properties

| Member | Description |
|---|---|
| `public static const SEP:String = "/"` | The separator. |

### Methods

#### Path.split

```as
public static function split(path:String):Array
```

The non-empty components of a path: "/a//b/" gives ["a", "b"].

#### Path.isAbsolute

```as
public static function isAbsolute(path:String):Boolean
```

True for a path that starts at the root ("/x", or "C:/x" for drives).

#### Path.normalize

```as
public static function normalize(path:String):String
```

Resolves "." and ".." and removes repeated and trailing separators; "" becomes ".".

#### Path.join

```as
public static function join(...parts):String
```

Joins the parts with separators and normalizes the result.

#### Path.dirname

```as
public static function dirname(path:String):String
```

Everything before the last component: "a/b/c.txt" gives "a/b", "c.txt" gives ".", "/a" gives "/".

#### Path.basename

```as
public static function basename(path:String, suffix:String = null):String
```

The last component; `suffix` is removed from its end when it matches.

#### Path.extension

```as
public static function extension(path:String):String
```

The text after the last dot of the last component, without the dot ("" when there is none).

#### Path.stem

```as
public static function stem(path:String):String
```

The last component without its extension.

#### Path.withExtension

```as
public static function withExtension(path:String, ext:String):String
```

The path with its extension replaced (or added); pass "" to remove it.

#### Path.relative

```as
public static function relative(from:String, to:String):String
```

`to` expressed relative to the directory `from` (both are normalized first).

#### constructor Path

```as
public function Path()
```

