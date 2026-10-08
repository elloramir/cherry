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
      var vec:Vector.<Number> = new Vector.<Number>();
      var arr:Array = [];

      for (var i:int = 0; i < 300000; i++) {
        vec.push(Number(i));
        arr.push(Number(i));
      }

      var vec_sum:Number = 0;
      for (var j:int = 0; j < vec.length; j++) {
        vec_sum += vec[j];
      }

      var arr_sum:Number = 0;
      for (var k:int = 0; k < arr.length; k++) {
        arr_sum += arr[k];
      }

      var expected_sum:Number = Number(300000) * Number(299999) / 2;

      trace(vec_sum == expected_sum);
      trace(arr_sum == expected_sum);

      var ba:ByteArray = new ByteArray();
      for (var b:int = 0; b < 400000; b++) {
        ba.writeByte(b & 255);
      }

      trace(ba.length);

      var ba_ok:Boolean = true;
      ba.position = 0;
      for (var c:int = 0; c < 400000; c++) {
        var byte_val:int = ba.readByte();
        if ((byte_val & 0xFF) != (c & 255)) {
          ba_ok = false;
        }
      }
      trace(ba_ok);

      var mem_initial:int = -1;

      for (var cycle:int = 0; cycle < 50; cycle++) {
        var temp_vec:Vector.<Number> = new Vector.<Number>();
        for (var p:int = 0; p < 70000; p++) {
          temp_vec.push(Number(p));
        }

        if (cycle == 0) {
          mem_initial = __memPages();
        }

        temp_vec = null;
      }

      var mem_final:int = __memPages();
      var mem_diff:int = mem_final - mem_initial;

      var stable:Boolean = mem_diff <= 10;
      trace("stable", stable);
    }
  }
}
