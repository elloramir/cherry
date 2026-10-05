package {
  public class Main {
    private function check(name:String, got:*, want:*):void {
      if (got != want) { throw new Error(name + ": got " + got + ", want " + want); }
    }

    public function Main() {
      var b:ByteArray = new ByteArray();
      check("default endian", b.endian, Endian.BIG_ENDIAN);
      b.writeByte(-2);
      b.writeShort(0x1234);
      b.writeInt(-100000);
      b.writeUnsignedInt(4000000000);
      b.writeFloat(1.5);
      b.writeDouble(-2.25);
      b.writeBoolean(true);
      b.writeUTF("héllo");
      b.writeUTFBytes("tail");
      check("length", b.length, 1 + 2 + 4 + 4 + 4 + 8 + 1 + 2 + 6 + 4);
      check("position", b.position, b.length);
      check("index", b[1], 0x12);
      b.position = 0;
      check("byte", b.readByte(), -2);
      check("short", b.readShort(), 0x1234);
      check("int", b.readInt(), -100000);
      check("uint", b.readUnsignedInt(), 4000000000);
      check("float", b.readFloat(), 1.5);
      check("double", b.readDouble(), -2.25);
      check("bool", b.readBoolean(), true);
      check("utf", b.readUTF(), "héllo");
      check("tail", b.readUTFBytes(4), "tail");
      check("available", b.bytesAvailable, 0);
      try { b.readByte(); trace("no eof"); } catch (e:EOFError) { check("eof id", e.errorID, 2030); }

      var l:ByteArray = new ByteArray();
      l.endian = Endian.LITTLE_ENDIAN;
      l.writeShort(0x1234);
      l.writeInt(0x01020304);
      l.writeDouble(3.5);
      check("le byte 0", l[0], 0x34);
      check("le byte 1", l[1], 0x12);
      check("le int byte", l[2], 0x04);
      l.position = 0;
      check("le short", l.readUnsignedShort(), 0x1234);
      check("le int", l.readInt(), 0x01020304);
      check("le double", l.readDouble(), 3.5);

      var c:ByteArray = new ByteArray();
      c.writeUTFBytes("abcdef");
      var d:ByteArray = new ByteArray();
      c.position = 2;
      c.readBytes(d, 0, 3);
      check("readBytes", d.toString(), "cde");
      check("readBytes position", c.position, 5);
      d.position = d.length;
      d.writeBytes(c, 0, 2);
      check("writeBytes", d.toString(), "cdeab");
      d.length = 2;
      check("shrink", d.toString(), "cd");
      d.length = 4;
      check("grow zero", d[3], 0);
      d.clear();
      check("clear", d.length, 0);

      var big:ByteArray = new ByteArray();
      for (var i:int = 0; i < 5000; i++) { big.writeByte(i); }
      check("grown", big[4999], 4999 & 255);
      trace("bytearray ok");
    }
  }
}
