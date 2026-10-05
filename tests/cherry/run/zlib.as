package {
  public class Main {
    private function bytesOf(hex:String):ByteArray {
      var b:ByteArray = new ByteArray();
      for (var i:int = 0; i < hex.length; i += 2) { b.writeByte(parseInt(hex.substr(i, 2), 16)); }
      b.position = 0;
      return b;
    }

    public function Main() {
      var text:String = "pack my box with five dozen liquor jugs. pack my box with five dozen liquor jugs. pack my box with five dozen liquor jugs. pack my box with five dozen liquor jugs. pack my box with five dozen liquor jugs. pack my box with five dozen liquor jugs. hsreltpusctapirhgwprrpmuehueqmxavycfysbjyaiptxmwznmxzsoeldbepgivnyujnqmslrsnshkvaitvwfwkrssdwugusijdcpupclzcneajnyndbtty";
      var zs:Array = ["7801016e0191fe7061636b206d7920626f782077697468206669766520646f7a656e206c6971756f72206a7567732e207061636b206d7920626f782077697468206669766520646f7a656e206c6971756f72206a7567732e207061636b206d7920626f782077697468206669766520646f7a656e206c6971756f72206a7567732e207061636b206d7920626f782077697468206669766520646f7a656e206c6971756f72206a7567732e207061636b206d7920626f782077697468206669766520646f7a656e206c6971756f72206a7567732e207061636b206d7920626f782077697468206669766520646f7a656e206c6971756f72206a7567732e20687372656c74707573637461706972686777707272706d7565687565716d7861767963667973626a7961697074786d777a6e6d787a736f656c646265706769766e79756a6e716d736c72736e73686b76616974767766776b727373647775677573696a6463707570636c7a636e65616a6e796e646274747901888caf","7801ddcad981c5200800c056a8e0f5e415c5281211afeab78f9def61e35ea8076cdbb07024787006f0ed0682829fb60e59a3fc80ff534cd24319ace28661ec292eee9dab86a4e1abdbcce39e23361f833c765d97eabed242f13670c44947337d554a1792f44e8363ae67bd5dc42f8d2a98bd636557aea360321df2768cf30701888caf","78daddcad981c5200800c056a8e0f5e415c5281211afeab78f9def61e35ea8076cdbb07024787006f0ed0682829fb60e59a3fc80ff534cd24319ace28661ec292eee9dab86a4e1abdbcce39e23361f833c765d97eabed242f13670c44947337d554a1792f44e8363ae67bd5dc42f8d2a98bd636557aea360321df2768cf30701888caf"];
      for (var k:int = 0; k < zs.length; k++) {
        var b:ByteArray = bytesOf(zs[k]);
        b.uncompress();
        if (b.toString() != text) { throw new Error("stream " + k + " decoded wrongly"); }
      }
      var c:ByteArray = new ByteArray();
      c.writeUTFBytes(text);
      c.compress();
      c.uncompress();
      if (c.toString() != text) { throw new Error("round trip failed"); }
      var raw:ByteArray = new ByteArray();
      raw.writeUTFBytes(text);
      raw.deflate();
      raw.inflate();
      if (raw.toString() != text) { throw new Error("raw round trip failed"); }
      var bad:ByteArray = new ByteArray();
      bad.writeUTFBytes("not a zlib stream at all");
      try { bad.uncompress(); trace("accepted garbage"); } catch (e:IOError) { trace("rejected", e.errorID); }
      trace("zlib ok");
    }
  }
}
