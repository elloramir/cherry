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

package cherry.math {
  /**
   * A small pseudo-random number generator (xorshift32) that gives the same numbers for the same seed, so a procedural result
   * can be repeated: a level, the look of a tile. `Rng.fromTime()` is for what has to differ every time.
   *
   * <pre>
   * var rng:Rng = new Rng(tileX + tileY * columns);
   * var variant:int = rng.integer(4);
   * </pre>
   */
  public class Rng {
    private var state:int;

    public function Rng(seed:int = 1) {
      reset(seed);
    }

    /** A generator that starts from the clock, so it gives other numbers every run. */
    public static function fromTime():Rng {
      return new Rng(int(getTimer() * 1000) ^ int(Date.now()));
    }

    /** Starts over from `seed`. */
    public function reset(seed:int):void {
      state = seed == 0 ? 0x2545F491 : seed;
      for (var i:int = 0; i < 4; i++) { next(); }
    }

    /** The next 32 bits. */
    public function next():int {
      state ^= state << 13;
      state ^= state >>> 17;
      state ^= state << 5;
      return state;
    }

    /** A whole number from 0 up to, not including, `max`. */
    public function integer(max:int):int {
      return int((next() >>> 1) % max);
    }

    /** A whole number from `min` up to, not including, `max`. */
    public function between(min:int, max:int):int {
      return min + integer(max - min);
    }

    /** A number from 0 up to, not including, 1. */
    public function fraction():Number {
      return (next() >>> 8) / 16777216;
    }

    /** True with the given probability, from 0 to 1. */
    public function chance(probability:Number):Boolean {
      return fraction() < probability;
    }

    /** -1 or 1. */
    public function sign():int {
      return (next() & 0x100) == 0 ? -1 : 1;
    }
  }
}
