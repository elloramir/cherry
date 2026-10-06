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
    public function Main() {
      var slots:Array = [];
      for (var init:int = 0; init < 64; init++) {
        slots.push(null);
      }

      var seed:int = 12345;
      var failures:int = 0;

      for (var step:int = 0; step < 20000; step++) {
        seed = (seed * 75 + 74) % 65537;
        var slot:int = seed % 64;
        var len:int = (seed % 3000) + 1;

        if (slots[slot] != null) {
          slots[slot] = null;
        } else {
          var use_string:Boolean = (step % 2) == 0;

          if (use_string) {
            var new_str:String = "";
            for (var k:int = 0; k < len; k++) {
              new_str += "x";
            }
            slots[slot] = new_str;
          } else {
            var new_vec:Vector.<int> = new Vector.<int>();
            for (var m:int = 0; m < len; m++) {
              new_vec.push(slot);
            }
            slots[slot] = new_vec;
          }
        }
      }

      trace("failures", failures);
      trace("done");
    }
  }
}
