package {
  import cherry.fs.FS;
  import cherry.graphics.image.Image;
  import cherry.test.Assert;

  public class Main {
    private function sample():Image {
      var image:Image = new Image(7, 5);
      var i:int = 0;
      while (i < 35) {
        var p:int = image.data.pointer + i * 4;
        __memStoreU8(p, i * 7 % 256);
        __memStoreU8(p + 1, i * 13 % 256);
        __memStoreU8(p + 2, i * 29 % 256);
        __memStoreU8(p + 3, 255 - i * 3);
        i += 1;
      }
      return image;
    }

    private function same(a:Image, b:Image, name:String):void {
      if (a.width != b.width || a.height != b.height) { throw new Error(name + ": size differs"); }
      var i:int = 0;
      while (i < a.width * a.height * 4) {
        if (__memLoadU8(a.data.pointer + i) != __memLoadU8(b.data.pointer + i)) { throw new Error(name + ": byte " + i + " differs"); }
        i += 1;
      }
    }

    public function Main() {
      var original:Image = sample();
      var formats:Array = ["png", "qoi", "bmp", "tga", "PNG"];
      var i:int = 0;
      while (i < formats.length) {
        var name:String = formats[i];
        same(original, Image.decode(original.encode(name)), name + " encode/decode");
        var path:String = "cherry-fs-test-detect." + name;
        original.save(path);
        same(original, Image.load(path), name + " save/load");
        FS.remove(path);
        i += 1;
      }
      Assert.throws("unknown format", "ArgumentError: unknown image format \"gif\"", function():void { original.encode("gif"); });
      Assert.throws("garbage", "Error: TGA data is truncated", function():void { Image.decode(new ByteArray()); });
      trace("detect ok");
    }
  }
}
