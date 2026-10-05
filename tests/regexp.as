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
      var r:RegExp = /a+b/;
      trace(r.test("xaab")); trace(r.test("xb"));
      var m:Array = /(\d+)-(\d+)/.exec("tel 555-1234 end");
      trace(m[0]); trace(m[1]); trace(m[2]); trace(m.index);
      var g:RegExp = /o/g;
      trace(g.exec("foo boo").index); trace(g.lastIndex); trace(g.exec("foo boo").index);
      trace(/^h.llo$/i.test("HELLO")); trace(/colou?r/.test("color")); trace(/(ab)+c/.test("ababc"));
      trace(/\bcat\b/.test("a cat sat")); trace(/\bcat\b/.test("concat"));
      trace(/x{2,3}/.test("xx")); trace(/a.*?c/.exec("abcabc")[0]); trace(/[^aeiou]+/.exec("aeixyz")[0]);
      trace(/(\w)\1/.test("hello")); trace(/foo(?=bar)/.test("foobar")); trace(/foo(?!bar)/.test("foobar"));
      var d:Number = 10 / 2 / 5; trace(d);
    }
  }
}
