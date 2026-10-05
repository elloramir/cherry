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

package {
  public class Main {
    public static function main():void {
      var s:String = "a,b,,c";
      var parts:Array = s.split(",");
      trace(parts.length); trace(parts);
      trace("abc".split("").join("-"));
      trace("hello world".replace("world", "there"));
      trace("hello".slice(1, 3)); trace("hello".slice(-3)); trace("hello".lastIndexOf("l"));
      trace("a".concat("b", "c")); trace("b".localeCompare("a"));
      trace(String.fromCharCode(72, 105));
      trace(Number.MAX_VALUE > 1e300); trace(int.MAX_VALUE); trace(int.MIN_VALUE); trace(uint.MAX_VALUE);
      trace("Hello".toUpperCase() + "Hello".toLowerCase()); trace("  pad ".length); trace("x".charCodeAt(0));
    }
  }
}
