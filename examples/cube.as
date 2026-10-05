/*
** Copyright (c) 2026 Elloramir
**
** Permission is hereby granted, free of charge, to any person obtaining a copy
** of this software and associated documentation files (the "Software"), to
** deal in the Software without restriction, including without limitation the
** rights to use, copy, modify, merge, publish, distribute, sublicense, and/or
** sell copies of the Software, and to permit persons to whom the Software is
** furnished to do so, subject to the following conditions:
**
** The above copyright notice and this permission notice shall be included in
** all copies or substantial portions of the Software.
**
** THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
** IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
** FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
** AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
** LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
** FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS
** IN THE SOFTWARE.
*/

package {
  import cherry.graphics.gpu.GPU;
  import cherry.system.Window;
  import cherry.system.Keyboard;

  public class Cube extends Window {
    public var angle:Number;
    private var gpu:GPU;

    public function Cube() {
      this.open("cherry cube", 960, 540);
    }

    override public function onInit():void {
      gpu = new GPU(this);
    }

    override public function onFrame():void {
      var dt:Number = this.deltaTime();
      if (dt > 0.05) { dt = 0.05; }
      if (Keyboard.isKeyDown(Keyboard.LEFT)) { angle -= 120 * dt; }
      else if (Keyboard.isKeyDown(Keyboard.RIGHT)) { angle += 120 * dt; }
      else { angle += 40 * dt; }

      gpu.clear(0.08, 0.08, 0.1, 1.0);
      gpu.setDepthTest(true);

      gpu.matrixMode(GPU.PROJECTION);
      gpu.loadIdentity();
      gpu.perspective(1.0, this.width() / this.height(), 0.1, 100);
      gpu.matrixMode(GPU.MODELVIEW);
      gpu.loadIdentity();
      gpu.translatef(0, 0, -3);
      gpu.rotatef(angle * 0.7, 1, 0, 0);
      gpu.rotatef(angle, 0, 1, 0);

      drawFaces();
    }

    private function face(r:Number, g:Number, b:Number,
        ax:Number, ay:Number, az:Number, bx:Number, by:Number, bz:Number,
        cx:Number, cy:Number, cz:Number, dx:Number, dy:Number, dz:Number):void {
      gpu.color3f(r, g, b);
      gpu.vertex3f(ax, ay, az);
      gpu.vertex3f(bx, by, bz);
      gpu.vertex3f(cx, cy, cz);
      gpu.vertex3f(dx, dy, dz);
    }

    private function drawFaces():void {
      var s:Number = 0.5;
      gpu.begin(GPU.QUADS);
      face(0.9, 0.2, 0.2, -s, -s,  s,  s, -s,  s,  s,  s,  s, -s,  s,  s);
      face(0.2, 0.9, 0.2, -s,  s, -s,  s,  s, -s,  s, -s, -s, -s, -s, -s);
      face(0.2, 0.3, 0.9, -s, -s, -s, -s, -s,  s, -s,  s,  s, -s,  s, -s);
      face(0.9, 0.9, 0.2,  s, -s,  s,  s, -s, -s,  s,  s, -s,  s,  s,  s);
      face(0.9, 0.3, 0.9, -s,  s,  s,  s,  s,  s,  s,  s, -s, -s,  s, -s);
      face(0.2, 0.9, 0.9, -s, -s, -s,  s, -s, -s,  s, -s,  s, -s, -s,  s);
      gpu.end();
    }
  }

  public class Main {
    public function Main() {
      new Cube();
    }
  }
}
