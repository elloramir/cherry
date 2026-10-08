package {
  import cherry.math.Rect;
  import cherry.graphics.image.Image;
  import cherry.test.Assert;

  public class Main {
    private function fill(image:Image, x:int, y:int, w:int, h:int, value:int):void {
      for (var j:int = y; j < y + h; j++) {
        for (var i:int = x; i < x + w; i++) { mem_store_i32(image.data.pointer + (j * image.width + i) * 4, value); }
      }
    }

    private function at(image:Image, x:int, y:int):int {
      return mem_load_i32(image.data.pointer + (y * image.width + x) * 4);
    }

    public function Main() {
      var src:Image = new Image(4, 4);
      fill(src, 0, 0, 4, 4, 0x11223344);
      fill(src, 1, 1, 2, 2, 0x55667788);
      var dst:Image = new Image(6, 6);
      dst.blit(src, 1, 1, 2, 2, 3, 2);
      Assert.eq("the pixels are copied", 0x55667788, at(dst, 3, 2));
      Assert.eq("up to the corner", 0x55667788, at(dst, 4, 3));
      Assert.eq("and nothing around", 0, at(dst, 2, 2));
      Assert.eq("not below", 0, at(dst, 3, 4));

      var clipped:Image = new Image(3, 3);
      clipped.blit(src, 0, 0, 4, 4, -1, -1);
      Assert.eq("what falls off the left and top is cut", 0x55667788, at(clipped, 0, 0));
      Assert.eq("and what falls off the right and bottom", 0x11223344, at(clipped, 2, 2));
      clipped.blit(src, 0, 0, 4, 4, 9, 9);
      Assert.eq("a copy outside does nothing", 0x11223344, at(clipped, 2, 2));

      var empty:Image = new Image(5, 5);
      Assert.isNull("an empty image has no opaque bounds", empty.opaqueBounds());
      mem_store_i32(empty.data.pointer + (3 * 5 + 1) * 4, 0x01000000);
      mem_store_i32(empty.data.pointer + (1 * 5 + 3) * 4, 0xff000000);
      var bounds:Rect = empty.opaqueBounds();
      Assert.eq("the bounds hold the pixels that show", "1,1,3,3", bounds.x + "," + bounds.y + "," + bounds.width + "," + bounds.height);
    }
  }
}
