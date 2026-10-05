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
    public function Main():void {
      var n:int = 0;
      outer: for (var i:int = 0; i < 4; i++) {
        for (var j:int = 0; j < 4; j++) {
          if (j == 2) { continue outer; }
          if (i == 3) { break outer; }
          n += 1;
        }
      }
      trace(n);
      blk: { trace("in"); if (n > 0) { break blk; } trace("skipped"); }
      var k:int = 0;
      loop: while (true) { k++; switch (k) { case 3: break loop; default: break; } }
      trace(k);
    }
  }
}
