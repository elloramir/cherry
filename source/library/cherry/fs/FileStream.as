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

package cherry.fs {
  /**
   * Sequential and random access to an open file: the reads and writes of ByteArray, applied to a file with a
   * cursor. Close the stream when done (it is closed when it is freed).
   */
  public class FileStream {
    private var handle:int;
    private var tmp:ByteArray = new ByteArray();
    private var name:String = "";

    /** Byte order of the multi-byte reads and writes ("bigEndian" unless changed). */
    public function get endian():String { return tmp.endian; }
    public function set endian(v:String):void { tmp.endian = v; }

    public function FileStream() {
    }

    /** Opens `file` (a File or a path) in one of the FileMode modes. */
    public function open(file:*, mode:String = "read"):void {
      if (handle != 0) { close(); }
      name = file is File ? File(file).path : String(file);
      var m:int = mode == FileMode.READ ? 0 : (mode == FileMode.WRITE ? 1 : (mode == FileMode.APPEND ? 2 : (mode == FileMode.UPDATE ? 3 : -1)));
      if (m < 0) { throw new ArgumentError("unknown file mode " + mode); }
      handle = fs_open(name, m);
      if (handle < 0) { handle = 0; throw fsError(name); }
    }

    /** True while a file is open. */
    public function get isOpen():Boolean { return handle != 0; }

    private function live():int {
      if (handle == 0) { throw new IOError("the stream is not open", 2029); }
      return handle;
    }

    /** The cursor, as a byte offset from the start. */
    public function get position():Number { return fs_handleTell(live()); }
    public function set position(p:Number):void {
      if (fs_handleSeek(live(), p) < 0) { throw fsError(name); }
    }

    /** Size of the file in bytes. */
    public function get length():Number { return fs_handleSize(live()); }

    /** Bytes between the cursor and the end of the file. */
    public function get bytesAvailable():Number { return length - position; }

    private function fill(n:int):ByteArray {
      tmp.clear();
      tmp.length = n;
      var got:int = n == 0 ? 0 : fs_handleRead(live(), tmp.pointer, n);
      if (got < 0) { throw fsError(name); }
      if (got < n) { throw new EOFError("Error #2030: End of file was encountered.", 2030); }
      tmp.position = 0;
      return tmp;
    }

    private function put():void {
      if (tmp.length > 0 && fs_handleWrite(live(), tmp.pointer, tmp.length) < 0) { throw fsError(name); }
      tmp.clear();
    }

    public function readByte():int { return fill(1).readByte(); }
    public function readUnsignedByte():int { return fill(1).readUnsignedByte(); }
    public function readBoolean():Boolean { return fill(1).readBoolean(); }
    public function readShort():int { return fill(2).readShort(); }
    public function readUnsignedShort():int { return fill(2).readUnsignedShort(); }
    public function readInt():int { return fill(4).readInt(); }
    public function readUnsignedInt():uint { return fill(4).readUnsignedInt(); }
    public function readFloat():Number { return fill(4).readFloat(); }
    public function readDouble():Number { return fill(8).readDouble(); }
    public function readUTFBytes(length:int):String { return fill(length).readUTFBytes(length); }
    public function readUTF():String { return readUTFBytes(readUnsignedShort()); }

    /** Reads `length` bytes (all that remain when 0) into `bytes` at `offset`. */
    public function readBytes(bytes:ByteArray, offset:int = 0, length:int = 0):void {
      var n:int = length == 0 ? bytesAvailable : length;
      var chunk:ByteArray = fill(n);
      chunk.readBytes(bytes, offset, n);
    }

    /** Everything from the cursor to the end, as text. */
    public function readText():String { return readUTFBytes(bytesAvailable); }

    public function writeByte(v:int):void { tmp.writeByte(v); put(); }
    public function writeBoolean(v:Boolean):void { tmp.writeBoolean(v); put(); }
    public function writeShort(v:int):void { tmp.writeShort(v); put(); }
    public function writeInt(v:int):void { tmp.writeInt(v); put(); }
    public function writeUnsignedInt(v:uint):void { tmp.writeUnsignedInt(v); put(); }
    public function writeFloat(v:Number):void { tmp.writeFloat(v); put(); }
    public function writeDouble(v:Number):void { tmp.writeDouble(v); put(); }
    public function writeUTFBytes(s:String):void { tmp.writeUTFBytes(s); put(); }
    public function writeUTF(s:String):void { tmp.writeUTF(s); put(); }

    /** Writes `length` bytes (all when 0) of `bytes` starting at `offset`. */
    public function writeBytes(bytes:ByteArray, offset:int = 0, length:int = 0):void {
      var n:int = length == 0 ? bytes.length - offset : length;
      if (offset < 0 || n < 0 || offset + n > bytes.length) { throw new RangeError("bytes out of range"); }
      if (n > 0 && fs_handleWrite(live(), bytes.pointer + offset, n) < 0) { throw fsError(name); }
    }

    /** Pushes buffered data to the disk. */
    public function flush():void {
      if (fs_handleFlush(live()) < 0) { throw fsError(name); }
    }

    /** Closes the file. */
    public function close():void {
      if (handle == 0) { return; }
      var h:int = handle;
      handle = 0;
      if (fs_handleClose(h) < 0) { throw fsError(name); }
    }

    public function dispose():void {
      if (handle != 0) {
        fs_handleClose(handle);
        handle = 0;
      }
    }
  }
}
