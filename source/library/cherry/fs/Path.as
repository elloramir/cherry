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
  /** Operations on path strings. Paths use "/" as separator; nothing here touches the disk. */
  public class Path {
    /** The separator. */
    public static const SEP:String = "/";

    /** The non-empty components of a path: "/a//b/" gives ["a", "b"]. */
    public static function split(path:String):Array {
      var out:Array = [];
      var parts:Array = path.split("/");
      for (var i:int = 0; i < parts.length; i++) {
        if (parts[i] != "") { out.push(parts[i]); }
      }
      return out;
    }

    /** True for a path that starts at the root ("/x", or "C:/x" for drives). */
    public static function isAbsolute(path:String):Boolean {
      if (path.length > 0 && path.charAt(0) == "/") { return true; }
      return path.length > 2 && path.charAt(1) == ":" && path.charAt(2) == "/";
    }

    /** Resolves "." and ".." and removes repeated and trailing separators; "" becomes ".". */
    public static function normalize(path:String):String {
      var absolute:Boolean = path.length > 0 && path.charAt(0) == "/";
      var out:Array = [];
      var parts:Array = path.split("/");
      for (var i:int = 0; i < parts.length; i++) {
        var p:String = parts[i];
        if (p == "" || p == ".") { continue; }
        if (p == "..") {
          if (out.length > 0 && out[out.length - 1] != "..") { out.pop(); }
          else if (!absolute) { out.push(".."); }
        } else {
          out.push(p);
        }
      }
      var s:String = out.join("/");
      if (absolute) { return "/" + s; }
      return s == "" ? "." : s;
    }

    /** Joins the parts with separators and normalizes the result. */
    public static function join(...parts):String {
      var items:Array = [];
      for (var i:int = 0; i < parts.length; i++) {
        var p:String = String(parts[i]);
        if (p != "") { items.push(p); }
      }
      return items.length == 0 ? "." : normalize(items.join("/"));
    }

    /** Everything before the last component: "a/b/c.txt" gives "a/b", "c.txt" gives ".", "/a" gives "/". */
    public static function dirname(path:String):String {
      var p:String = path;
      while (p.length > 1 && p.charAt(p.length - 1) == "/") { p = p.substr(0, p.length - 1); }
      var i:int = p.lastIndexOf("/");
      if (i < 0) { return "."; }
      if (i == 0) { return "/"; }
      return p.substr(0, i);
    }

    /** The last component; `suffix` is removed from its end when it matches. */
    public static function basename(path:String, suffix:String = null):String {
      var p:String = path;
      while (p.length > 1 && p.charAt(p.length - 1) == "/") { p = p.substr(0, p.length - 1); }
      var name:String = p.substr(p.lastIndexOf("/") + 1);
      if (suffix != null && suffix.length > 0 && name.length > suffix.length && name.substr(name.length - suffix.length) == suffix) {
        name = name.substr(0, name.length - suffix.length);
      }
      return name;
    }

    /** The text after the last dot of the last component, without the dot ("" when there is none). */
    public static function extension(path:String):String {
      var name:String = basename(path);
      var i:int = name.lastIndexOf(".");
      if (i <= 0) { return ""; }
      return name.substr(i + 1);
    }

    /** The last component without its extension. */
    public static function stem(path:String):String {
      var name:String = basename(path);
      var i:int = name.lastIndexOf(".");
      return i <= 0 ? name : name.substr(0, i);
    }

    /** The path with its extension replaced (or added); pass "" to remove it. */
    public static function withExtension(path:String, ext:String):String {
      var dir:String = dirname(path);
      var name:String = stem(path) + (ext == "" ? "" : "." + ext);
      return dir == "." && path.indexOf("/") < 0 ? name : join(dir, name);
    }

    /** `to` expressed relative to the directory `from` (both are normalized first). */
    public static function relative(from:String, to:String):String {
      var a:Array = split(normalize(from));
      var b:Array = split(normalize(to));
      var i:int = 0;
      while (i < a.length && i < b.length && a[i] == b[i]) { i += 1; }
      var out:Array = [];
      for (var k:int = i; k < a.length; k++) { out.push(".."); }
      for (var j:int = i; j < b.length; j++) { out.push(b[j]); }
      return out.length == 0 ? "." : out.join("/");
    }
  }
}
