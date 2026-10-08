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
  /** Byte order of the multi-byte reads and writes of a ByteArray. */
  public class Endian {
    public static const BIG_ENDIAN:String = "bigEndian";
    public static const LITTLE_ENDIAN:String = "littleEndian";
  }

  /**
   * A growable sequence of bytes with a read/write cursor. Reads and writes use the byte order in `endian`
   * (big endian unless changed, as in ActionScript 3); reading past the end throws an EOFError.
   */
  public class ByteArray {
    /** The cursor: the index of the next byte to read or write. */
    public var position:int;
    private var data:int;
    private var cap:int;
    private var size:int;
    private var little:Boolean;

    public function ByteArray() {
    }

    /** Number of bytes. Growing fills with zeros; shrinking moves the cursor back if it was past the end. */
    public function get length():int { return size; }

    public function set length(n:int):void {
      if (n < 0) { throw new RangeError("invalid length " + n); }
      if (n > size) {
        reserve(n);
        __memFill(data + size, 0, n - size);
      }
      size = n;
      if (position > n) { position = n; }
    }

    /** Bytes between the cursor and the end. */
    public function get bytesAvailable():int { return size - position; }

    /** "bigEndian" (the default) or "littleEndian". */
    public function get endian():String { return little ? Endian.LITTLE_ENDIAN : Endian.BIG_ENDIAN; }

    public function set endian(v:String):void {
      if (v != Endian.BIG_ENDIAN && v != Endian.LITTLE_ENDIAN) { throw new ArgumentError("unknown byte order " + v); }
      little = v == Endian.LITTLE_ENDIAN;
    }

    /** Address of the bytes in linear memory, for natives and textures (valid until the array grows). */
    public function get pointer():int { return data; }

    private function reserve(n:int):void {
      if (n <= cap) { return; }
      var nc:int = cap < 64 ? 64 : cap * 2;
      while (nc < n) { nc = nc * 2; }
      var nd:int = memAlloc(nc);
      if (size > 0) { __memCopy(nd, data, size); }
      memFree(data);
      data = nd;
      cap = nc;
    }

    private function room(n:int):void {
      var end:int = position + n;
      if (end > size) {
        reserve(end);
        if (position > size) { __memFill(data + size, 0, position - size); }
        size = end;
      }
    }

    private function need(n:int):void {
      if (position + n > size) { throw new EOFError("Error #2030: End of file was encountered.", 2030); }
    }

    public function dispose():void {
      memFree(data);
      data = 0;
      cap = 0;
      size = 0;
    }

    /** Empties the array and resets the cursor. */
    public function clear():void {
      size = 0;
      position = 0;
    }

    public function __get(i:int):int {
      if (i < 0 || i >= size) { return 0; }
      return __memLoadU8(data + i);
    }

    public function __set(i:int, v:int):void {
      if (i < 0) { throw new RangeError("index " + i + " is negative"); }
      if (i >= size) { length = i + 1; }
      __memStoreU8(data + i, v);
    }

    public function readByte():int {
      need(1);
      var v:int = __memLoadU8(data + position);
      position += 1;
      return v >= 128 ? v - 256 : v;
    }

    public function readUnsignedByte():int {
      need(1);
      var v:int = __memLoadU8(data + position);
      position += 1;
      return v;
    }

    public function readBoolean():Boolean { return readUnsignedByte() != 0; }

    public function readUnsignedShort():int {
      need(2);
      var a:int = __memLoadU8(data + position);
      var b:int = __memLoadU8(data + position + 1);
      position += 2;
      return little ? a | (b << 8) : b | (a << 8);
    }

    public function readShort():int {
      var v:int = readUnsignedShort();
      return v >= 32768 ? v - 65536 : v;
    }

    public function readInt():int {
      need(4);
      var p:int = data + position;
      var a:int = __memLoadU8(p);
      var b:int = __memLoadU8(p + 1);
      var c:int = __memLoadU8(p + 2);
      var d:int = __memLoadU8(p + 3);
      position += 4;
      return little ? a | (b << 8) | (c << 16) | (d << 24) : d | (c << 8) | (b << 16) | (a << 24);
    }

    public function readUnsignedInt():uint { return uint(readInt()); }

    /** A 16.16 fixed point number (Aseprite's FIXED). */
    public function readFixed():Number { return readInt() / 65536; }

    private function load8(order:Boolean):int {
      var s:int = scratch8();
      var i:int = 0;
      var p:int = data + position;
      if (order) {
        while (i < 8) { __memStoreU8(s + i, __memLoadU8(p + i)); i += 1; }
      } else {
        while (i < 8) { __memStoreU8(s + i, __memLoadU8(p + 7 - i)); i += 1; }
      }
      return s;
    }

    public function readFloat():Number {
      need(4);
      var s:int = scratch8();
      var p:int = data + position;
      var i:int = 0;
      while (i < 4) { __memStoreU8(s + i, __memLoadU8(little ? p + i : p + 3 - i)); i += 1; }
      position += 4;
      return __memLoadF32(s);
    }

    public function readDouble():Number {
      need(8);
      var s:int = load8(little);
      position += 8;
      return __memLoadF64(s);
    }

    /** `length` bytes as text (UTF-8). */
    public function readUTFBytes(length:int):String {
      need(length);
      var s:String = strCopy(data + position, length);
      position += length;
      return s;
    }

    /** A string with a 16 bit length in front. */
    public function readUTF():String {
      return readUTFBytes(readUnsignedShort());
    }

    /** Copies `length` bytes (all that remain when 0) into `bytes` at `offset`; the cursor of `bytes` is untouched. */
    public function readBytes(bytes:ByteArray, offset:int = 0, length:int = 0):void {
      var n:int = length == 0 ? size - position : length;
      need(n);
      var keep:int = bytes.position;
      bytes.position = offset;
      bytes.copyIn(data + position, n);
      bytes.position = keep;
      position += n;
    }

    internal function copyIn(src:int, n:int):void {
      room(n);
      __memCopy(data + position, src, n);
      position += n;
    }

    public function writeByte(v:int):void {
      room(1);
      __memStoreU8(data + position, v);
      position += 1;
    }

    public function writeBoolean(v:Boolean):void { writeByte(v ? 1 : 0); }

    public function writeShort(v:int):void {
      room(2);
      var p:int = data + position;
      if (little) { __memStoreU8(p, v); __memStoreU8(p + 1, v >> 8); }
      else { __memStoreU8(p, v >> 8); __memStoreU8(p + 1, v); }
      position += 2;
    }

    public function writeInt(v:int):void {
      room(4);
      var p:int = data + position;
      if (little) {
        __memStoreU8(p, v); __memStoreU8(p + 1, v >> 8); __memStoreU8(p + 2, v >> 16); __memStoreU8(p + 3, v >> 24);
      } else {
        __memStoreU8(p, v >> 24); __memStoreU8(p + 1, v >> 16); __memStoreU8(p + 2, v >> 8); __memStoreU8(p + 3, v);
      }
      position += 4;
    }

    public function writeUnsignedInt(v:uint):void { writeInt(int(v)); }

    public function writeFloat(v:Number):void {
      var s:int = scratch8();
      __memStoreF32(s, v);
      room(4);
      var p:int = data + position;
      var i:int = 0;
      while (i < 4) { __memStoreU8(p + i, __memLoadU8(little ? s + i : s + 3 - i)); i += 1; }
      position += 4;
    }

    public function writeDouble(v:Number):void {
      var s:int = scratch8();
      __memStoreF64(s, v);
      room(8);
      var p:int = data + position;
      var i:int = 0;
      while (i < 8) { __memStoreU8(p + i, __memLoadU8(little ? s + i : s + 7 - i)); i += 1; }
      position += 8;
    }

    /** The text as UTF-8, without a length. */
    public function writeUTFBytes(s:String):void {
      var n:int = strLen(s);
      room(n);
      __memCopy(data + position, __strAddr(s), n);
      position += n;
    }

    /** The text with a 16 bit length in front. */
    public function writeUTF(s:String):void {
      var n:int = strLen(s);
      if (n > 65535) { throw new RangeError("string too long for writeUTF"); }
      writeShort(n);
      writeUTFBytes(s);
    }

    /** Appends `length` bytes (all when 0) of `bytes` starting at `offset`. */
    public function writeBytes(bytes:ByteArray, offset:int = 0, length:int = 0):void {
      var n:int = length == 0 ? bytes.size - offset : length;
      if (offset < 0 || n < 0 || offset + n > bytes.size) { throw new RangeError("bytes out of range"); }
      room(n);
      __memCopy(data + position, bytes.data + offset, n);
      position += n;
    }

    /** The bytes as UTF-8 text. */
    public function toString():String {
      return strCopy(data, size);
    }

    /** Replaces the contents with the zlib compressed form of themselves. */
    public function compress():void { takeOver(zlibWrite(data, size, true)); }

    /** Replaces the contents with the data decompressed from a zlib stream. */
    public function uncompress():void { takeOver(zlibRead(data, size, true)); }

    /** Raw deflate, without the zlib header and checksum. */
    public function deflate():void { takeOver(zlibWrite(data, size, false)); }

    /** Raw inflate, for data without the zlib header and checksum. */
    public function inflate():void { takeOver(zlibRead(data, size, false)); }

    internal function takeOver(other:ByteArray):void {
      memFree(data);
      data = other.data;
      cap = other.cap;
      size = other.size;
      other.data = 0;
      other.cap = 0;
      other.size = 0;
      position = 0;
    }

    internal function setBuffer(p:int, capacity:int, n:int):void {
      data = p;
      cap = capacity;
      size = n;
    }
  }
}
