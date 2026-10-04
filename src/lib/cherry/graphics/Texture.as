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

    public function draw(x:Number, y:Number, scale:Number = 1):void {
      GPU.setTexture(id);
      GPU.begin(GPU.QUADS);
      GPU.texCoord2f(0, 0); GPU.vertex2f(x, y);
      GPU.texCoord2f(1, 0); GPU.vertex2f(x + width * scale, y);
      GPU.texCoord2f(1, 1); GPU.vertex2f(x + width * scale, y + height * scale);
      GPU.texCoord2f(0, 1); GPU.vertex2f(x, y + height * scale);
      GPU.end();
      GPU.setTexture(0);
    }

    public function dispose():void {
      GPU.unloadTexture(id);
      id = 0;
    }
  }
}
