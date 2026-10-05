package {
  import cherry.graphics.PackItem;
  import cherry.graphics.RectPacker;

  public class Main {
    private var seed:int = 12345;

    private function rnd(n:int):int {
      seed = (seed * 1103515245 + 12345) & 0x7fffffff;
      return (seed >> 8) % n;
    }

    private function check(name:String, got:*, want:*):void {
      if (got != want) { throw new Error(name + ": got " + got + ", want " + want); }
    }

    private function valid(p:RectPacker, name:String):void {
      var items:Array = p.items;
      for (var i:int = 0; i < items.length; i++) {
        var a:PackItem = items[i];
        if (!a.placed) { throw new Error(name + ": item " + i + " not placed"); }
        if (a.x < 0 || a.y < 0 || a.right > p.width || a.bottom > p.height) {
          throw new Error(name + ": item " + i + " outside the bin");
        }
        if (a.rotated) {
          check(name + " rotated size", a.width + "x" + a.height, a.sourceHeight + "x" + a.sourceWidth);
        } else {
          check(name + " size", a.width + "x" + a.height, a.sourceWidth + "x" + a.sourceHeight);
        }
        for (var j:int = i + 1; j < items.length; j++) {
          var b:PackItem = items[j];
          var apart:Boolean = a.right + p.padding <= b.x || b.right + p.padding <= a.x ||
            a.bottom + p.padding <= b.y || b.bottom + p.padding <= a.y;
          if (!apart) { throw new Error(name + ": items " + i + " and " + j + " overlap"); }
        }
      }
    }

    public function Main() {
      var p:RectPacker = new RectPacker();
      check("empty pack", p.pack(), true);
      check("empty size", p.width + "x" + p.height, "0x0");

      p.add(10, 20, "a");
      check("single", p.pack(), true);
      check("single size", p.width + "x" + p.height, "10x20");
      check("single place", p.find("a").x + "," + p.find("a").y, "0,0");
      check("find missing", p.find("zzz"), null);

      p = new RectPacker();
      for (var i:int = 0; i < 60; i++) { p.add(4 + rnd(40), 4 + rnd(40), "r" + i); }
      check("random pack", p.pack(), true);
      valid(p, "random");
      check("random tag", p.find("r17").tag, "r17");
      if (p.occupancy < 0.6) { throw new Error("poor occupancy " + p.occupancy); }

      p = new RectPacker();
      p.padding = 2;
      for (i = 0; i < 40; i++) { p.add(8 + rnd(24), 8 + rnd(24)); }
      check("padded pack", p.pack(), true);
      valid(p, "padded");

      p = new RectPacker();
      p.powerOfTwo = true;
      for (i = 0; i < 25; i++) { p.add(10 + rnd(20), 10 + rnd(20)); }
      check("pow2 pack", p.pack(), true);
      valid(p, "pow2");
      check("pow2 width", (p.width & (p.width - 1)) == 0, true);
      check("pow2 height", (p.height & (p.height - 1)) == 0, true);

      p = new RectPacker();
      p.allowRotation = true;
      p.add(100, 10, "tall");
      p.add(100, 10, "tall2");
      check("rotation fixed", p.packInto(10, 200), true);
      valid(p, "rotation");
      check("rotated flag", p.find("tall").rotated && p.find("tall2").rotated, true);

      p = new RectPacker();
      p.add(60, 60, "a");
      p.add(60, 60, "b");
      p.add(60, 60, "c");
      check("overflow", p.packInto(100, 100), false);
      check("unplaced count", p.unplaced.length, 2);
      check("placed one", p.items.length - p.unplaced.length, 1);
      check("fixed size kept", p.width + "x" + p.height, "100x100");

      p = new RectPacker();
      p.maxWidth = 64;
      p.maxHeight = 64;
      p.add(100, 10, "wide");
      p.add(10, 10, "small");
      check("too big", p.pack(), false);
      check("too big unplaced", p.unplaced[0].tag, "wide");
      check("small placed", p.find("small").placed, true);

      p.clear();
      check("cleared", p.items.length, 0);
      try { p.add(-1, 2); trace("accepted a negative size"); } catch (e:ArgumentError) { }
      trace("rect packer ok");
    }
  }
}
