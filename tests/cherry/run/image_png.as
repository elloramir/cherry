package {
  import cherry.fs.FS;
  import cherry.graphics.image.Image;
  import cherry.graphics.image.Png;
  import cherry.test.Assert;

  public class Main {
    private function px(image:Image, x:int, y:int):int {
      var p:int = image.data.pointer + (y * image.width + x) * 4;
      return mem_load_u8(p) * 16777216 + mem_load_u8(p + 1) * 65536 + mem_load_u8(p + 2) * 256 + mem_load_u8(p + 3);
    }

    private function rgba(r:int, g:int, b:int, a:int):int {
      return r * 16777216 + g * 65536 + b * 256 + a;
    }

    public function Main() {
      var d:String = "tests/cherry/data/";
      var image:Image = Image.load(d + "rgba.png");
      Assert.eq("rgba size", "4x3", image.width + "x" + image.height);
      var y:int = 0;
      while (y < 3) {
        var x:int = 0;
        while (x < 4) {
          Assert.eq("rgba " + x + "," + y, rgba(x * 60 + 10, y * 50 + 20, (x + y) * 30 + 5, 255 - x * 40), px(image, x, y));
          x += 1;
        }
        y += 1;
      }

      var rgb:Image = Image.load(d + "rgb.png");
      Assert.eq("rgb is opaque", rgba(70, 70, 65, 255), px(rgb, 1, 1));

      var gray:Image = Image.load(d + "gray.png");
      Assert.eq("gray", rgba(140, 140, 140, 255), px(gray, 2, 1));

      var ga:Image = Image.load(d + "graya.png");
      Assert.eq("gray with alpha", rgba(180, 180, 180, 105), px(ga, 3, 0));

      var pal:Image = Image.load(d + "palette.png");
      Assert.eq("palette color", rgba(255, 0, 0, 255), px(pal, 0, 0));
      Assert.eq("palette transparent entry", rgba(0, 255, 0, 0), px(pal, 1, 0));
      Assert.eq("palette last entry", rgba(10, 20, 30, 255), px(pal, 3, 0));

      var noise:Image = Image.load(d + "noise.png");
      var hex:String = FS.readText(d + "noise.txt");
      var bad:int = 0;
      y = 0;
      while (y < 30) {
        x = 0;
        while (x < 40) {
          var want:String = hex.substr((y * 40 + x) * 8, 8);
          var p:int = noise.data.pointer + (y * 40 + x) * 4;
          var got:String = "";
          var k:int = 0;
          while (k < 4) {
            var v:int = mem_load_u8(p + k);
            got += (v < 16 ? "0" : "") + v.toString(16);
            k += 1;
          }
          if (got != want) { bad += 1; }
          x += 1;
        }
        y += 1;
      }
      Assert.eq("filtered rows decode", 0, bad);

      Assert.throws("not a png", "Error: not a PNG file", function():void { Png.decode(new ByteArray()); });
      Assert.throws("missing file", "IOError", function():void { Image.load(d + "missing.png"); });
    }
  }
}
