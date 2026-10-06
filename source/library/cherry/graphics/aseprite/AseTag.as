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

package cherry.graphics.aseprite {
  /** A named range of frames. */
  public class AseTag {
    /** Directions. */
    public static const FORWARD:int = 0;
    public static const REVERSE:int = 1;
    public static const PING_PONG:int = 2;
    public static const PING_PONG_REVERSE:int = 3;

    public var name:String = "";
    /** First and last frame, inclusive. */
    public var from:int;
    public var to:int;
    public var direction:int;
    /** How many times the range plays; 0 means forever. */
    public var repeat:int;
    /** Color of the tag in the editor, 0xRRGGBB. */
    public var color:uint;
    public var userData:String = "";

    /** Number of frames in the range. */
    public function get length():int { return to - from + 1; }
  }
}
