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
  /** An object-style handle on a path, in the manner of ActionScript's File. */
  public class File {
    /** The path this object stands for. */
    public var path:String;

    public function File(path:String = ".") {
      this.path = path;
    }

    /** The home directory of the user. */
    public static function get userDirectory():File { return new File(FS.home()); }

    /** The directory for temporary files. */
    public static function get temporaryDirectory():File { return new File(FS.temp()); }

    /** The directory for the saved data of applications. */
    public static function get dataDirectory():File { return new File(FS.dataDir()); }

    /** The directory for configuration files. */
    public static function get configDirectory():File { return new File(FS.configDir()); }

    /** The directory that holds the running program. */
    public static function get applicationDirectory():File { return new File(FS.executableDir()); }

    /** The current working directory. */
    public static function get workingDirectory():File { return new File(FS.cwd()); }

    /** The last component of the path. */
    public function get name():String { return Path.basename(path); }

    /** The extension without the dot ("" when there is none). */
    public function get extension():String { return Path.extension(path); }

    /** The name without the extension. */
    public function get stem():String { return Path.stem(path); }

    /** The directory that holds this one. */
    public function get parent():File { return new File(Path.dirname(path)); }

    public function get exists():Boolean { return FS.exists(path); }
    public function get isFile():Boolean { return FS.isFile(path); }
    public function get isDirectory():Boolean { return FS.isDirectory(path); }
    public function get isAbsolute():Boolean { return Path.isAbsolute(path); }

    /** Size in bytes (-1 when missing). */
    public function get size():Number { return FS.size(path); }

    /** The time of the last change, or null when the path does not exist. */
    public function get modificationDate():Date {
      var ms:Number = FS.modified(path);
      return ms < 0 ? null : new Date(ms);
    }

    /** The file `child` below this directory. */
    public function resolvePath(child:String):File {
      return new File(Path.join(path, child));
    }

    /** This path made absolute and free of links; the path must exist. */
    public function canonicalize():void {
      path = FS.absolute(path);
    }

    /** Creates the directory and the ones above it. */
    public function createDirectory():void { FS.mkdir(path, true); }

    /** Deletes the file. */
    public function deleteFile():void { FS.remove(path); }

    /** Deletes the directory; with `deleteContents` everything inside it goes too. */
    public function deleteDirectory(deleteContents:Boolean = false):void {
      if (deleteContents) { FS.removeAll(path); } else { FS.remove(path); }
    }

    public function copyTo(destination:File, overwrite:Boolean = false):void { FS.copy(path, destination.path, overwrite); }
    public function moveTo(destination:File, overwrite:Boolean = false):void { FS.move(path, destination.path, overwrite); }

    /** The entries of this directory as File objects, sorted by name. */
    public function getDirectoryListing():Array {
      var names:Array = FS.list(path);
      var out:Array = [];
      for (var i:int = 0; i < names.length; i++) { out.push(resolvePath(names[i])); }
      return out;
    }

    /** The names of the entries of this directory. */
    public function listNames():Array { return FS.list(path); }

    public function readText():String { return FS.readText(path); }
    public function readLines():Array { return FS.readLines(path); }
    public function readBytes():ByteArray { return FS.readBytes(path); }
    public function writeText(text:String):void { FS.writeText(path, text); }
    public function appendText(text:String):void { FS.appendText(path, text); }
    public function writeBytes(bytes:ByteArray):void { FS.writeBytes(path, bytes); }

    public function toString():String { return path; }
  }
}
