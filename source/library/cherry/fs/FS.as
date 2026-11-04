/*
** Copyright (c) 2026 Elloramir
**
** Permission is hereby granted, free of charge, to any person obtaining a copy
** of this software and associated documentation files (the "Software"), to
** deal in the Software without restriction, including without limitation the
** rights to use, copy, modify, merge, publish, distribute, sublicense, and/or
** sell copies of the Software, and to permit persons to whom the Software is
** furnished to do so, subject to the following conditions:
**
** The above copyright notice and this permission notice shall be included in
** all copies or substantial portions of the Software.
**
** THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
** IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
** FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
** AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
** LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
** FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS
** IN THE SOFTWARE.
*/

package cherry.fs {
  /**
   * File system operations on paths. Queries (`exists`, `isFile`, ...) answer false or -1 instead of
   * failing; everything else throws an IOError that names the path and the reason.
   */
  public class FS {
    /** True when something exists at `path` (a file, a directory, ...). */
    public static function exists(path:String):Boolean { return fs_kind(path) != 0; }

    /** True for a regular file. */
    public static function isFile(path:String):Boolean { return fs_kind(path) == 1; }

    /** True for a directory. */
    public static function isDirectory(path:String):Boolean { return fs_kind(path) == 2; }

    /** Size in bytes, or -1 when the path does not exist. */
    public static function size(path:String):Number { return fs_size(path); }

    /** Last modification time in milliseconds since 1970, or -1. */
    public static function modified(path:String):Number { return fs_mtime(path); }

    /** The whole file as text (UTF-8). */
    public static function readText(path:String):String {
      var n:Number = fs_size(path);
      if (n < 0) { throw fsError(path); }
      var buf:int = memAlloc(n + 1);
      var got:int = fs_read(path, buf, n);
      if (got < 0) { memFree(buf); throw fsError(path); }
      var s:String = strCopy(buf, got);
      memFree(buf);
      return s;
    }

    /** The lines of a text file, without the line breaks ("\r\n" is understood). */
    public static function readLines(path:String):Array {
      var text:String = readText(path);
      var lines:Array = text.split("\n");
      if (lines.length > 0 && lines[lines.length - 1] == "") { lines.pop(); }
      for (var i:int = 0; i < lines.length; i++) {
        var l:String = lines[i];
        if (l.length > 0 && l.charAt(l.length - 1) == "\r") { lines[i] = l.substr(0, l.length - 1); }
      }
      return lines;
    }

    /** The whole file as bytes, with the cursor at the start. */
    public static function readBytes(path:String):ByteArray {
      var n:Number = fs_size(path);
      if (n < 0) { throw fsError(path); }
      var bytes:ByteArray = new ByteArray();
      bytes.length = n;
      if (n > 0 && fs_read(path, bytes.pointer, n) < 0) { throw fsError(path); }
      return bytes;
    }

    /** Creates or replaces the file with `text`. */
    public static function writeText(path:String, text:String):void {
      if (fs_write(path, __strAddr(text), strLen(text), 0) < 0) { throw fsError(path); }
    }

    /** Adds `text` at the end of the file, creating it when needed. */
    public static function appendText(path:String, text:String):void {
      if (fs_write(path, __strAddr(text), strLen(text), 1) < 0) { throw fsError(path); }
    }

    /** Creates or replaces the file with the bytes. */
    public static function writeBytes(path:String, bytes:ByteArray):void {
      if (fs_write(path, bytes.pointer, bytes.length, 0) < 0) { throw fsError(path); }
    }

    /** Adds the bytes at the end of the file, creating it when needed. */
    public static function appendBytes(path:String, bytes:ByteArray):void {
      if (fs_write(path, bytes.pointer, bytes.length, 1) < 0) { throw fsError(path); }
    }

    /** Creates a directory; with `parents` the missing directories above it are created too. */
    public static function mkdir(path:String, parents:Boolean = true):void {
      if (!parents) {
        if (fs_mkdir(path) < 0) { throw fsError(path); }
        return;
      }
      var parts:Array = Path.split(path);
      var cur:String = path.length > 0 && path.charAt(0) == "/" ? "/" : "";
      var i:int = 0;
      // a drive ("C:/x" on Windows) is a root, like "/"
      if (cur == "" && parts.length > 0 && String(parts[0]).length == 2 && String(parts[0]).charAt(1) == ":") { cur = parts[0] + "/"; i = 1; }
      for (; i < parts.length; i++) {
        cur = cur == "" ? parts[i] : (cur.charAt(cur.length - 1) == "/" ? cur + parts[i] : cur + "/" + parts[i]);
        if (fs_kind(cur) == 2) { continue; }
        if (fs_mkdir(cur) < 0 && fs_kind(cur) != 2) { throw fsError(cur); }
      }
    }

    /** Deletes a file or an empty directory. */
    public static function remove(path:String):void {
      if (fs_remove(path) < 0) { throw fsError(path); }
    }

    /** Deletes a file, or a directory with everything inside it. Missing paths are ignored. */
    public static function removeAll(path:String):void {
      var kind:int = fs_kind(path);
      if (kind == 0) { return; }
      if (kind == 2) {
        var names:Array = list(path);
        for (var i:int = 0; i < names.length; i++) { removeAll(Path.join(path, names[i])); }
      }
      remove(path);
    }

    /** Renames or moves a file or directory (on the same disk). */
    public static function rename(from:String, to:String):void {
      if (fs_rename(from, to) < 0) { throw fsError(from); }
    }

    /** Copies a file; `overwrite` false refuses to replace an existing target. */
    public static function copy(from:String, to:String, overwrite:Boolean = true):void {
      if (!overwrite && exists(to)) { throw new IOError(to + ": file exists", 17); }
      var target:String = isDirectory(to) ? Path.join(to, Path.basename(from)) : to;
      writeBytes(target, readBytes(from));
    }

    /** Moves a file, copying it when a plain rename is not possible. */
    public static function move(from:String, to:String, overwrite:Boolean = true):void {
      if (!overwrite && exists(to)) { throw new IOError(to + ": file exists", 17); }
      if (fs_rename(from, to) < 0) {
        copy(from, to, overwrite);
        remove(from);
      }
    }

    /** The names of the entries of a directory, sorted. */
    public static function list(path:String):Array {
      var total:int = fs_list(path);
      if (total < 0) { throw fsError(path); }
      var buf:int = memAlloc(total + 1);
      fs_listRead(buf, total);
      var text:String = strCopy(buf, total);
      memFree(buf);
      var names:Array = text.split("\n");
      if (names.length > 0 && names[names.length - 1] == "") { names.pop(); }
      return names;
    }

    /**
     * The paths under `path` (each starts with `path`) for which `filter` returns true; all of them when
     * `filter` is null. The filter gets the path and a flag that is true for directories.
     */
    public static function find(path:String, filter:Function = null, recursive:Boolean = true):Array {
      var out:Array = [];
      var names:Array = list(path);
      for (var i:int = 0; i < names.length; i++) {
        var full:String = Path.join(path, names[i]);
        var dir:Boolean = isDirectory(full);
        if (filter == null || filter(full, dir)) { out.push(full); }
        if (dir && recursive) {
          var inner:Array = find(full, filter, true);
          for (var j:int = 0; j < inner.length; j++) { out.push(inner[j]); }
        }
      }
      return out;
    }

    /** Sets the modification time (milliseconds since 1970); creates an empty file when the path is missing and `ms` is negative. */
    public static function touch(path:String, ms:Number = -1):void {
      if (!exists(path)) { writeText(path, ""); }
      if (ms >= 0 && fs_touch(path, ms) < 0) { throw fsError(path); }
    }

    /** The current working directory. */
    public static function get cwd():String {
      var buf:int = memAlloc(4096);
      var s:String = fsString(fs_getCwd(buf, 4096), buf);
      if (s == null) { throw fsError("."); }
      return s;
    }

    /** Changes the working directory. */
    public static function chdir(path:String):void {
      if (fs_chdir(path) < 0) { throw fsError(path); }
    }

    /** The absolute path of an existing file or directory, with links resolved. */
    public static function absolute(path:String):String {
      var buf:int = memAlloc(4096);
      var s:String = fsString(fs_realPath(path, buf, 4096), buf);
      if (s == null) { throw fsError(path); }
      return s;
    }

    private static function special(which:int):String {
      var buf:int = memAlloc(4096);
      var s:String = fsString(fs_dir(which, buf, 4096), buf);
      if (s == null) { throw fsError("directory " + which); }
      return s;
    }

    /** The home directory of the user. */
    public static function get home():String { return special(0); }

    /** The directory for temporary files. */
    public static function get temp():String { return special(1); }

    /** The directory for the data of applications (saves, caches that matter). */
    public static function get dataDir():String { return special(2); }

    /** The directory for configuration files. */
    public static function get configDir():String { return special(3); }

    /** The directory for data that can be recreated. */
    public static function get cacheDir():String { return special(4); }

    /** The directory that holds the running program. */
    public static function get executableDir():String { return special(5); }

    private static var tempCount:int;

    /** A path in the temporary directory that does not exist yet (the file is not created). */
    public static function tempPath(prefix:String = "cherry", ext:String = ""):String {
      var base:String = temp;
      while (true) {
        tempCount += 1;
        var name:String = prefix + "-" + int(getTimer()) + "-" + int(Math.random() * 1000000) + "-" + tempCount + (ext == "" ? "" : "." + ext);
        var full:String = Path.join(base, name);
        if (!exists(full)) { return full; }
      }
      return null;
    }
  }
}
