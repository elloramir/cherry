package {
  import cherry.graphics.aseprite.Aseprite;
  import cherry.graphics.aseprite.AseCel;
  import cherry.graphics.aseprite.AseFrame;
  import cherry.graphics.aseprite.AseLayer;
  import cherry.graphics.aseprite.AseSlice;
  import cherry.graphics.aseprite.AseSliceKey;
  import cherry.graphics.aseprite.AseSheet;
  import cherry.graphics.aseprite.AseTag;

  public class Main {
    private function check(name:String, got:*, want:*):void {
      if (got != want) { throw new Error(name + ": got " + got + ", want " + want); }
    }

    private function pixel(img:ByteArray, w:int, x:int, y:int):String {
      var i:int = (y * w + x) * 4;
      return img[i] + "," + img[i + 1] + "," + img[i + 2] + "," + img[i + 3];
    }

    private function basic():void {
      var ase:Aseprite = Aseprite.load("tests/data/basic.aseprite");
      check("size", ase.width + "x" + ase.height, "8x8");
      check("depth", ase.colorDepth, 32);
      check("frames", ase.frames.length, 3);
      check("layers", ase.layers.length, 3);
      check("duration 0", AseFrame(ase.frames[0]).duration, 100);
      check("duration 2", AseFrame(ase.frames[2]).duration, 300);
      check("total", ase.duration(), 600);

      var glow:AseLayer = ase.layer("Glow");
      check("layer blend", glow.blend, AseLayer.SCREEN);
      check("layer opacity", glow.opacity, 128);
      check("layer visible", glow.visible, true);
      check("hidden layer", ase.layer("Hidden").visible, false);
      check("layer user data", ase.layer("Hidden").userData, "layer note");
      check("layer user color", ase.layer("Hidden").userColor, 0x04010203);
      check("layer index", ase.layerIndex("Base"), 0);

      var walk:AseTag = ase.tag("walk");
      check("tag range", walk.from + "-" + walk.to, "0-2");
      check("tag direction", walk.direction, AseTag.PING_PONG);
      check("tag repeat", walk.repeat, 3);
      check("tag color", walk.color, 0xff0000);
      check("tag user data", walk.userData, "walk tag");
      check("tag two", ase.tag("idle").userData, "idle tag");
      check("tag length", walk.length, 3);
      check("sequence", ase.sequence(walk).join(","), "0,1,2,1");
      check("missing tag", ase.tag("nope"), null);

      var slice:AseSlice = ase.slice("hitbox");
      var key:AseSliceKey = slice.keyAt(2);
      check("slice key", key.x + "," + key.y + "," + key.width + "," + key.height, "1,2,3,4");
      check("slice center", key.center.join(","), "1,1,1,1");
      check("slice pivot", key.pivot.join(","), "1,0");

      var cel:AseCel = AseFrame(ase.frames[0]).celOf(0);
      check("cel user data", cel.userData, "base cel");
      check("cel type", cel.type, AseCel.COMPRESSED);
      check("linked type", AseFrame(ase.frames[1]).celOf(0).type, AseCel.LINKED);

      var f0:ByteArray = ase.renderFrame(0);
      check("f0 length", f0.length, 8 * 8 * 4);
      check("f0 base", pixel(f0, 8, 2, 2), "200,50,50,255");
      check("f0 screen", pixel(f0, 8, 3, 3), "200,50,153,255");
      check("f0 empty", pixel(f0, 8, 0, 0), "0,0,0,0");
      check("f0 outside", pixel(f0, 8, 7, 7), "0,0,0,0");
      var withHidden:ByteArray = ase.renderFrame(0, true);
      check("hidden drawn", pixel(withHidden, 8, 0, 0), "9,9,9,255");
      var f1:ByteArray = ase.renderFrame(1);
      check("f1 linked", pixel(f1, 8, 2, 2), "200,50,50,255");
      check("f1 translucent screen", pixel(f1, 8, 4, 4), "203,91,60,255");
      var f2:ByteArray = ase.renderFrame(2);
      check("f2 base", pixel(f2, 8, 0, 0), "10,20,30,255");
      check("f2 empty", pixel(f2, 8, 3, 3), "0,0,0,0");
      var baseOnly:ByteArray = ase.renderFrame(0, false, function(l:AseLayer):Boolean { return l.name == "Base"; });
      check("filter", pixel(baseOnly, 8, 3, 3), "200,50,50,255");

      var sheet:AseSheet = ase.sheet(2, 1);
      check("sheet size", sheet.width + "x" + sheet.height, "19x19");
      check("sheet rects", sheet.rects.length, 3);
      check("sheet frame 2", pixel(sheet.pixels, sheet.width, 1 + 9 + 0, 1 + 9 + 0), "10,20,30,255");
      try { ase.renderFrame(3); trace("rendered a missing frame"); } catch (e:RangeError) { }
    }

    private function others():void {
      var idx:Aseprite = Aseprite.load("tests/data/indexed.aseprite");
      check("indexed depth", idx.colorDepth, 8);
      var img:ByteArray = idx.renderFrame(0);
      check("indexed red", pixel(img, 4, 1, 0), "255,0,0,255");
      check("indexed blue", pixel(img, 4, 3, 0), "0,0,255,255");
      check("indexed zero", pixel(img, 4, 0, 2), "0,0,0,0");
      check("palette", idx.palette[4], 255);

      var gray:Aseprite = Aseprite.load("tests/data/gray.aseprite");
      var g:ByteArray = gray.renderFrame(0);
      check("gray black", pixel(g, 2, 0, 0), "0,0,0,255");
      check("gray mid", pixel(g, 2, 1, 0), "128,128,128,255");
      check("gray clear", pixel(g, 2, 0, 1).substr(-1), "0");
      check("gray alpha", pixel(g, 2, 1, 1), "64,64,64,128");

      var map:Aseprite = Aseprite.load("tests/data/tilemap.aseprite");
      check("tilesets", map.tilesets.length, 1);
      check("tile size", map.tileset(0).tileWidth, 2);
      var t:ByteArray = map.renderFrame(0);
      check("tile red", pixel(t, 4, 1, 1), "255,0,0,255");
      check("tile empty", pixel(t, 4, 2, 0), "0,0,0,0");
      check("flip x a", pixel(t, 4, 0, 2), "0,0,255,255");
      check("flip x b", pixel(t, 4, 1, 2), "0,255,0,255");
      check("flip y a", pixel(t, 4, 2, 2), "0,0,255,255");
      check("flip y b", pixel(t, 4, 2, 3), "0,255,0,255");
    }

    private function broken():void {
      var junk:ByteArray = new ByteArray();
      for (var i:int = 0; i < 200; i++) { junk.writeByte(i); }
      junk.position = 0;
      try { Aseprite.parse(junk); trace("accepted junk"); } catch (e:IOError) { check("junk", e.message.indexOf("not a valid Aseprite file") == 0, true); }
      var cut:ByteArray = new ByteArray();
      cut.writeBytes(cherry.fs.FS.readBytes("tests/data/basic.aseprite"), 0, 300);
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
