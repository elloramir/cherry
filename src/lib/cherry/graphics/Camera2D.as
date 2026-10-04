package cherry.graphics {
  import cherry.gpu.GPU;

  public class Camera2D {
    public var x:Number;
    public var y:Number;
    public var zoom:Number;
    public var rotation:Number;

    public function Camera2D() {
      x = 0;
      y = 0;
      zoom = 1;
      rotation = 0;
    }

    public function apply():void {
      GPU.matrixMode(GPU.MODELVIEW);
      GPU.loadIdentity();
      GPU.translatef(-x, -y, 0);
      GPU.rotatef(-rotation, 0, 0, 1);
      GPU.scalef(zoom, zoom, 1);
    }
  }
}
