package {
  import cherry.fs.FS;
  import cherry.graphics.aseprite.Aseprite;
  import cherry.graphics.aseprite.AseCel;
  import cherry.graphics.aseprite.AseFrame;
  import cherry.graphics.aseprite.AseLayer;
  import cherry.graphics.aseprite.AseSlice;
  import cherry.graphics.aseprite.AseSliceKey;
  import cherry.graphics.aseprite.AseTag;
  import cherry.graphics.aseprite.AseTileset;

  public class Main {
    private function check(name:String, got:*, want:*):void {
      if (got != want) { throw new Error(name + ": got " + got + ", want " + want); }
    }

    private function bytes(b:ByteArray):String {
      var out:Array = [];
      for (var i:int = 0; i < b.length; i++) { out.push(b[i]); }
      return out.join(",");
    }

    private function basic():void {
      var ase:Aseprite = Aseprite.load("tests/cherry/data/basic.aseprite");
      check("size", ase.width + "x" + ase.height, "8x8");
      check("depth", ase.colorDepth, 32);
      check("speed", ase.speed, 100);
      check("layer opacity flag", ase.layerOpacityValid, true);
      check("frames", ase.frames.length, 3);
      check("layers", ase.layers.length, 3);
      check("duration 0", AseFrame(ase.frames[0]).duration, 100);
      check("duration 2", AseFrame(ase.frames[2]).duration, 300);

      var base:AseLayer = ase.layer("Base");
      check("base type", base.type, AseLayer.IMAGE);
      check("base blend", base.blend, AseLayer.NORMAL);
      check("base opacity", base.opacity, 255);
      var glow:AseLayer = ase.layer("Glow");
      check("glow blend", glow.blend, AseLayer.SCREEN);
      check("glow opacity", glow.opacity, 128);
      check("glow flags", glow.flags, 3);
      check("glow visible", glow.visible, true);
      check("hidden layer", ase.layer("Hidden").visible, false);
      check("layer user data", ase.layer("Hidden").userData, "layer note");
      check("layer user color", ase.layer("Hidden").userColor, 0x04010203);
      check("layer index", ase.layerIndex("Glow"), 1);
      check("missing layer", ase.layer("nope"), null);
      check("visible by index", ase.layerVisible(2), false);

      var walk:AseTag = ase.tag("walk");
      check("tag range", walk.from + "-" + walk.to, "0-2");
      check("tag direction", walk.direction, AseTag.PING_PONG);
      check("tag repeat", walk.repeat, 3);
      check("tag color", walk.color, 0xff0000);
      check("tag user data", walk.userData, "walk tag");
      check("tag two", ase.tag("idle").userData, "idle tag");
      check("tag length", walk.length, 3);
      check("missing tag", ase.tag("nope"), null);

      var slice:AseSlice = ase.slice("hitbox");
      var key:AseSliceKey = slice.keyAt(2);
      check("slice key", key.x + "," + key.y + "," + key.width + "," + key.height, "1,2,3,4");
      check("slice center", key.center.join(","), "1,1,1,1");
      check("slice pivot", key.pivot.join(","), "1,0");

      var cel:AseCel = AseFrame(ase.frames[0]).celOf(0);
      check("cel type", cel.type, AseCel.COMPRESSED);
      check("cel position", cel.x + "," + cel.y, "2,2");
      check("cel size", cel.width + "x" + cel.height, "4x4");
      check("cel data length", cel.data.length, 4 * 4 * 4);
      check("cel pixel", bytes(cel.data).substr(0, 17), "200,50,50,255,200");
      check("cel user data", cel.userData, "base cel");
      var raw:AseCel = AseFrame(ase.frames[0]).celOf(1);
      check("raw type", raw.type, AseCel.RAW);
      check("raw data", bytes(raw.data), "0,0,255,255,0,0,255,255,0,0,255,255,0,0,255,255");
      var linked:AseCel = AseFrame(ase.frames[1]).celOf(0);
      check("linked type", linked.type, AseCel.LINKED);
      check("linked frame", linked.linkedFrame, 0);
      check("resolved", ase.resolveCel(linked), cel);
      check("no cel", AseFrame(ase.frames[2]).celOf(1), null);
    }

    private function others():void {
      var idx:Aseprite = Aseprite.load("tests/cherry/data/indexed.aseprite");
      check("indexed depth", idx.colorDepth, 8);
      check("transparent index", idx.transparentIndex, 0);
      check("palette size", idx.palette.length, 4 * 4);
      check("palette red", idx.palette[4] + "," + idx.palette[5] + "," + idx.palette[6] + "," + idx.palette[7], "255,0,0,255");
      check("background layer", idx.layer("bg").isBackground, true);
      check("indexed data", bytes(AseFrame(idx.frames[0]).celOf(0).data), "0,1,2,3,1,1,2,2,0,0,0,3,3,2,1,0");

      var gray:Aseprite = Aseprite.load("tests/cherry/data/gray.aseprite");
      check("gray depth", gray.colorDepth, 16);
      check("gray data", bytes(AseFrame(gray.frames[0]).celOf(0).data), "0,255,128,255,255,0,64,128");

      var map:Aseprite = Aseprite.load("tests/cherry/data/tilemap.aseprite");
      check("tilesets", map.tilesets.length, 1);
      var ts:AseTileset = map.tileset(0);
      check("tile size", ts.tileWidth + "x" + ts.tileHeight, "2x2");
      check("tile count", ts.tileCount, 3);
      check("tileset data", ts.data.length, 3 * 2 * 2 * 4);
      check("tileset empty first", ts.emptyFirst, true);
      check("tilemap layer", map.layer("map").type, AseLayer.TILEMAP);
      check("tilemap layer set", map.layer("map").tileset, 0);
      var cel:AseCel = AseFrame(map.frames[0]).celOf(0);
      check("tilemap type", cel.type, AseCel.TILEMAP);
      check("tilemap size", cel.width + "x" + cel.height, "2x2");
      cel.data.endian = Endian.LITTLE_ENDIAN;
      check("tile 0", cel.data.readUnsignedInt() & cel.tileMask, 1);
      check("tile 1", cel.data.readUnsignedInt() & cel.tileMask, 0);
      var flipped:uint = cel.data.readUnsignedInt();
      check("flip x", (flipped & cel.flipXMask) != 0, true);
      check("flip x tile", flipped & cel.tileMask, 2);
    }

    private function broken():void {
      var junk:ByteArray = new ByteArray();
      for (var i:int = 0; i < 200; i++) { junk.writeByte(i); }
      junk.position = 0;
      try { Aseprite.parse(junk); trace("accepted junk"); } catch (e:IOError) { check("junk", e.message.indexOf("not a valid Aseprite file") == 0, true); }
      var cut:ByteArray = new ByteArray();
      cut.writeBytes(FS.readBytes("tests/cherry/data/basic.aseprite"), 0, 300);
      cut.position = 0;
      try { Aseprite.parse(cut); trace("accepted a truncated file"); } catch (e:IOError) { }
    }

    public function Main() {
      basic();
      others();
      broken();
      trace("aseprite ok");
    }
  }
}
