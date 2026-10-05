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
  import cherry.collections.Dictionary;
  public class Main {
    public function Main():void {
      var d:Dictionary = new Dictionary();
      var i:int = 0;
      while (i < 500) { d.set(i, i * 2); d.set("k" + i, i); i += 1; }
      trace(d.count);
      var s:int = 0;
      i = 0;
      while (i < 500) { s += d.get(i); s += d.get("k" + i); i += 1; }
      trace(s);
      i = 0;
      while (i < 500) { d.remove(i); i += 2; }
      trace(d.count);
      trace(d.has(0)); trace(d.has(1)); trace(d.get(3)); trace(d.get("k4"));
      d.set(1, "one"); trace(d.get(1)); trace(d.count);
    }
  }
}
