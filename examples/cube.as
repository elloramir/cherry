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
  import cherry.math.Matrix4;
  import cherry.graphics.Color;
  import cherry.graphics.FrameBuffer;
  import cherry.graphics.OpenGL;
  import cherry.graphics.Shader;
  import cherry.system.Keyboard;
  import cherry.system.Window;

  /** A spinning cube drawn straight with OpenGL, no batcher: the geometry is uploaded once and drawn with a perspective matrix. */
  public class Main {
    private static const VERTEX:String =
      "#version 300 es\n" +
      "uniform mat4 mvp;\n" +
      "layout(location = 0) in vec3 position;\n" +
      "layout(location = 1) in vec4 color;\n" +
      "out vec4 tint;\n" +
      "void main() {\n" +
      "  gl_Position = mvp * vec4(position, 1.0);\n" +
      "  tint = color;\n" +
      "}\n";

    private static const FRAGMENT:String =
      "#version 300 es\n" +
      "precision highp float;\n" +
      "in vec4 tint;\n" +
      "out vec4 frag_color;\n" +
      "void main() { frag_color = tint; }\n";

    // bytes of a vertex: a position in 3D and a color
    private static const STRIDE:int = 16;

    public var angle:Number;
    private var mvp:Matrix4 = new Matrix4();
    private var shader:Shader;
    private var vao:int;
    private var vertices:int;
    private var indices:int;
    private var corners:int;

    public function Main() {
      Window.open("cherry cube", 960, 540);
      Window.setInitEvent(onInit);
      Window.setFrameEvent(onFrame);
    }

    private function onInit():void {
      vertices = mem_alloc(24 * STRIDE);
      indices = mem_alloc(36 * 4);
      var s:Number = 0.5;
      face(0.9, 0.2, 0.2, -s, -s,  s,  s, -s,  s,  s,  s,  s, -s,  s,  s);
      face(0.2, 0.9, 0.2, -s,  s, -s,  s,  s, -s,  s, -s, -s, -s, -s, -s);
      face(0.2, 0.3, 0.9, -s, -s, -s, -s, -s,  s, -s,  s,  s, -s,  s, -s);
      face(0.9, 0.9, 0.2,  s, -s,  s,  s, -s, -s,  s,  s, -s,  s,  s,  s);
      face(0.9, 0.3, 0.9, -s,  s,  s,  s,  s,  s,  s,  s, -s, -s,  s, -s);
      face(0.2, 0.9, 0.9, -s, -s, -s,  s, -s, -s,  s, -s,  s, -s, -s,  s);

      shader = new Shader(VERTEX, FRAGMENT);
      vao = OpenGL.genVertexArray();
      var vbo:int = OpenGL.genBuffer();
      var ibo:int = OpenGL.genBuffer();
      OpenGL.bindVertexArray(vao);
      OpenGL.bindBuffer(OpenGL.ARRAY_BUFFER, vbo);
      OpenGL.bufferData(OpenGL.ARRAY_BUFFER, 24 * STRIDE, vertices, OpenGL.STATIC_DRAW);
      OpenGL.bindBuffer(OpenGL.ELEMENT_ARRAY_BUFFER, ibo);
      OpenGL.bufferData(OpenGL.ELEMENT_ARRAY_BUFFER, 36 * 4, indices, OpenGL.STATIC_DRAW);
      OpenGL.enableVertexAttribArray(0);
      OpenGL.vertexAttribPointer(0, 3, OpenGL.FLOAT, 0, STRIDE, 0);
      OpenGL.enableVertexAttribArray(1);
      OpenGL.vertexAttribPointer(1, 4, OpenGL.UNSIGNED_BYTE, 1, STRIDE, 12);
      OpenGL.bindVertexArray(0);
    }

    private function onFrame():void {
      var dt:Number = Window.deltaTime();
      if (dt > 0.05) { dt = 0.05; }
      if (Keyboard.isDown(Keyboard.LEFT)) { angle -= 120 * dt; }
      else if (Keyboard.isDown(Keyboard.RIGHT)) { angle += 120 * dt; }
      else { angle += 40 * dt; }

      mvp.perspective(1.0, Window.width() / Window.height(), 0.1, 100);
      mvp.translate(0, 0, -3);
      mvp.rotate(angle * 0.7 * Math.PI / 180, 1, 0, 0);
      mvp.rotate(angle * Math.PI / 180, 0, 1, 0);

      FrameBuffer.bind(null);
      FrameBuffer.clear(new Color(0.08, 0.08, 0.1, 1.0));
      OpenGL.enable(OpenGL.DEPTH_TEST);
      OpenGL.depthFunc(OpenGL.LEQUAL);
      OpenGL.disable(OpenGL.BLEND);
      shader.setMatrix("mvp", mvp);
      shader.use();
      OpenGL.bindVertexArray(vao);
      OpenGL.drawElements(OpenGL.TRIANGLES, 36, OpenGL.UNSIGNED_INT, 0);
      OpenGL.bindVertexArray(0);
    }

    // writes the four vertices of a face, in one color, and the six indices of its two triangles
    private function face(r:Number, g:Number, b:Number,
        ax:Number, ay:Number, az:Number, bx:Number, by:Number, bz:Number,
        cx:Number, cy:Number, cz:Number, dx:Number, dy:Number, dz:Number):void {
      var rgba:int = int(r * 255) | (int(g * 255) << 8) | (int(b * 255) << 16) | (255 << 24);
      vertex(ax, ay, az, rgba);
      vertex(bx, by, bz, rgba);
      vertex(cx, cy, cz, rgba);
      vertex(dx, dy, dz, rgba);
      var first:int = corners - 4;
      var order:Array = [0, 1, 2, 0, 2, 3];
      for (var i:int = 0; i < 6; i++) { mem_store_i32(indices + ((corners / 4 - 1) * 6 + i) * 4, first + int(order[i])); }
    }

    private function vertex(x:Number, y:Number, z:Number, rgba:int):void {
      var at:int = vertices + corners * STRIDE;
      mem_store_f32(at, x);
      mem_store_f32(at + 4, y);
      mem_store_f32(at + 8, z);
      mem_store_i32(at + 12, rgba);
      corners += 1;
    }
  }
}
