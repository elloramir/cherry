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
      var o:Object = {name: "cherry", n: 3, ok: true, list: [1, 2, {x: null}], s: "q\"\n"};
      var text:String = JSON.stringify(o);
      trace(text);
      var back:Object = JSON.parse(text);
      trace(back.name); trace(back.n); trace(back.ok); trace(back.list.length); trace(back.s);
      trace(JSON.stringify([1, "a", false, null]));
      trace(JSON.stringify({a: [1, 2]}, null, 2));
      var arr:Array = JSON.parse("[1, 2.5, -3e2, \"x\\u0041\", [], {}]");
      trace(arr.length); trace(arr[2]); trace(arr[3]);
      try { JSON.parse("{bad}"); } catch (e:Error) { trace("error"); }
    }
  }
}
