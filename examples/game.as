package {
  import cherry.gpu.GPU;
  import cherry.system.Window;
  import cherry.system.Keyboard;
  import cherry.system.Time;

  public function init():void {
    trace("game init");
  }

  public function frame():void {
    GPU.clearColor(0.1, 0.1, 0.12, 1.0);
    GPU.clear();
    GPU.matrixMode(GPU.PROJECTION);
    GPU.loadIdentity();
    GPU.ortho(0, Window.width(), Window.height(), 0, -1, 1);
    GPU.matrixMode(GPU.MODELVIEW);
    GPU.loadIdentity();
    GPU.begin(GPU.QUADS);
    GPU.color4f(1, 0, 0, 1);
    GPU.vertex2f(100, 100);
    GPU.vertex2f(300, 100);
    GPU.vertex2f(300, 300);
    GPU.vertex2f(100, 300);
    GPU.end();
    GPU.draw();
  }
}
