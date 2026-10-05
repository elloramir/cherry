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
  /** The image a layer has in one frame. */
  public class AseCel {
    /** Cel types. */
    public static const RAW:int = 0;
    public static const LINKED:int = 1;
    public static const COMPRESSED:int = 2;
    public static const TILEMAP:int = 3;

    /** Index of the layer. */
    public var layer:int;
    /** Position of the image inside the sprite. */
    public var x:int;
    public var y:int;
    /** 0 to 255. */
    public var opacity:int = 255;
    public var type:int;
    /** Drawing order inside the same layer: cels sort by layer index plus z-index. */
    public var zIndex:int;
    /** Size of the image in pixels (in tiles for a tilemap). */
    public var width:int;
    public var height:int;
    /** For a linked cel, the frame whose cel of the same layer is shown. */
    public var linkedFrame:int = -1;
    /** The pixels as stored in the file (color depth of the sprite), or the 32 bit tile numbers of a tilemap. */
    public var data:ByteArray;
    /** Tilemap: mask of the tile id inside each 32 bit entry and the flip flags. */
    public var tileMask:uint = 0x1fffffff;
    public var flipXMask:uint = 0x20000000;
    public var flipYMask:uint = 0x40000000;
    public var flipDiagonalMask:uint = 0x80000000;
    /** The pixels converted to RGBA (filled on demand). */
    public var rgba:ByteArray;
    public var userData:String = "";
    public var userColor:uint;
  }
}
