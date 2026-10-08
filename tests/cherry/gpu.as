// Needs a display and a graphics driver, so it is not part of test.sh: cherry run tests/cherry/gpu.as
// A shader with a uniform set on the Shader draws into a frame buffer, and the pixel has the color it should.
package {
  import cherry.graphics.Batcher;
  import cherry.graphics.Color;
  import cherry.graphics.FrameBuffer;
  import cherry.graphics.OpenGL;
  import cherry.graphics.Shader;
  import cherry.system.Window;

  public class Main {
    private static const FRAGMENT:String =
      "#version 300 es\n" +
      "precision highp float;\n" +
      "uniform sampler2D tex;\n" +
      "uniform vec4 boost;\n" +
      "in vec2 uv;\n" +
      "in vec4 tint;\n" +
      "in vec4 mode;\n" +
      "out vec4 frag_color;\n" +
      "void main() { frag_color = tint * boost; }\n";
    public function Main() {
      Window.open("shader test", 64, 64);
      Window.setInitEvent(init);
    }
    private function init():void {
      var fb:FrameBuffer = new FrameBuffer(8, 8);
      var shader:Shader = new Shader(Batcher.VERTEX_SHADER, FRAGMENT);
      trace(shader.uniformCount + " uniforms, " + shader.attributeCount + " attributes");
      for (var i:int = 0; i < shader.uniformCount; i++) { trace("  " + shader.uniformName(i) + " type " + shader.uniformType(i) + " at " + shader.uniformLocation(shader.uniformName(i))); }
      shader.setVec4("boost", 0.5, 1, 0, 1);
      var b:Batcher = new Batcher();
      b.setFrameBuffer(fb);
      b.color(1, 1, 1, 1);
      b.pushShader(shader);
      b.rect(0, 0, 8, 8);
      b.popShader();
      FrameBuffer.bind(fb);
      FrameBuffer.clear(new Color(0, 0, 1, 1));
      b.render();
      var px:int = mem_alloc(4);
      OpenGL.readPixels(2, 2, 1, 1, OpenGL.RGBA, OpenGL.UNSIGNED_BYTE, px);
      var red:int = mem_load_i32(px) & 255;
      var green:int = (mem_load_i32(px) >> 8) & 255;
      var blue:int = (mem_load_i32(px) >> 16) & 255;
      Window.close();
      if (red != 128 || green != 255 || blue != 0) { throw new Error("the shader drew " + red + "," + green + "," + blue + ", not 128,255,0"); }
    }
  }
}
