package cherry.graphics {
  import cherry.gpu.GPU;

  public class Texture {
    public var id:int;
    public var width:int;
    public var height:int;

    public function Texture(pixels:int, width:int, height:int) {
      this.id = GPU.loadTexture(pixels, width, height);
      this.width = width;
      this.height = height;
    }

    public function dispose():void {
      GPU.unloadTexture(id);
      id = 0;
    }
  }
}
