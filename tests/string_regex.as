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
      trace("a1b22c333".replace(/\d+/g, "#"));
      trace("john smith".replace(/(\w+) (\w+)/, "$2, $1"));
      trace("hello".replace(/l/g, function(m:String, idx:int, s:String):String { return m.toUpperCase() + idx; }));
      trace("a, b;c".split(/[,;] ?/).join("|"));
      trace("abc".split(/(?:)/).join("-"));
      trace("x-y".split("-").length);
      trace("find 42 here".search(/\d+/)); trace("none".search(/\d/));
      var m:Array = "k1=v1,k2=v2".match(/(\w+)=(\w+)/g);
      trace(m.length); trace(m.join(" "));
      var one:Array = "ab12".match(/([a-z]+)(\d+)/);
      trace(one[1]); trace(one[2]); trace(one.index);
      trace("none".match(/\d/));
      trace("aaa".replace("a", "b")); trace("CaSe".replace(/case/i, "x"));
      var re:RegExp = new RegExp("^[a-z]+@[a-z]+\\.com$");
      trace(re.test("me@site.com")); trace(re.test("bad@site.org")); trace(re.source); trace(re);
    }
  }
}
