package {
  import cherry.graphics.aseprite.Aseprite;
  import cherry.graphics.image.Image;
  import cherry.test.Assert;

  public class Main {
    private function pixel(image:Image, x:int, y:int):String {
      var at:int = (y * image.width + x) * 4;
      return image.data[at] + "," + image.data[at + 1] + "," + image.data[at + 2] + "," + image.data[at + 3];
    }

    public function Main() {
      var ase:Aseprite = Aseprite.load("tests/cherry/data/basic.aseprite");
      var frame:Image = ase.render(0);
      Assert.eq("size", "8x8", frame.width + "x" + frame.height);
      Assert.eq("outside every cel it is transparent", "0,0,0,0", pixel(frame, 0, 7));
      Assert.eq("a cel is put where it says", "200,50,50,255", pixel(frame, 2, 2));
      Assert.eq("and only its own size", "0,0,0,0", pixel(frame, 6, 2));
      Assert.eq("a hidden layer is left out", "0,0,0,0", pixel(frame, 0, 0));
      Assert.eq("a layer is mixed in by its opacity", "99,24,152,255", pixel(frame, 3, 3));

      var linked:Image = ase.render(1);
      Assert.eq("a linked cel draws the cel it links to", "200,50,50,255", pixel(linked, 2, 2));
      Assert.eq("another frame has other cels", "10,20,30,255", pixel(ase.render(2), 0, 0));
    }
  }
}
