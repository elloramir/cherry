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

package cherry.system {
  /**
   * What the program costs, read from the runtime: how many blocks of memory it asks for and gives back, and how big its memory is.
   * Every `new` of an object, a string or a box is a block, so the allocations of a frame say how much garbage it makes. Use a
   * `Profiler` to record them frame after frame.
   */
  public class Perf {
    /** Blocks allocated since the program started (the count wraps at 4 billion). */
    public static function get allocations():Number { return unsigned(__memLoadI32(16)); }

    /** Blocks freed since the program started. */
    public static function get frees():Number { return unsigned(__memLoadI32(148)); }

    /** Blocks in use now. */
    public static function get liveBlocks():Number {
      var live:Number = allocations - frees;
      return live < 0 ? live + 4294967296 : live;
    }

    /** Bytes the heap has handed out from its first byte to its highest one: what was ever in use at once, rounded up to the blocks. */
    public static function get heapBytes():Number { return unsigned(__memLoadI32(8)) - unsigned(__memLoadI32(4)); }

    /** Bytes of memory the program owns (the heap and the rest). It only grows. */
    public static function get memoryBytes():Number { return __memPages() * 65536; }

    /** Milliseconds since the program started, with fractions. */
    public static function now():Number { return getTimer(); }

    private static function unsigned(v:int):Number { return v < 0 ? v + 4294967296 : v; }
  }
}
