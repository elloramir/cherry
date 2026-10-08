// Needs a display and a graphics driver, so it is not part of test.sh: cherry run tests/cherry/gpu.as
// What the graphics layer promises, checked on pixels and on the state of OpenGL; it throws on the first thing that is not so.
package {
  import cherry.graphics.Batcher;
  import cherry.graphics.Color;
  import cherry.graphics.FrameBuffer;
  import cherry.graphics.OpenGL;
  import cherry.graphics.Shader;
  import cherry.graphics.Texture;
  import cherry.graphics.font.Font;
  import cherry.gui.Command;
  import cherry.gui.GUI;
  import cherry.system.Window;

  public class Main {
    private static const FRAGMENT:String =
      "#version 300 es\n" +
      "precision highp float;\n" +
      "uniform sampler2D tex;\n" +
      "uniform vec4 boost;\n" +
      "uniform mat3 unused3;\n" +
      "uniform uint count;\n" +
      "in vec2 uv;\n" +
      "in vec4 tint;\n" +
      "in vec4 mode;\n" +
      "out vec4 frag_color;\n" +
      "void main() { frag_color = tint * boost * float(count + uint(unused3[0][0] > 5.0 ? 1 : 1)) ; }\n";

    public function Main() {
      Window.open("gpu test", 64, 64);
      Window.setInitEvent(init);
      Window.setFrameEvent(frame);
    }

    // the pixel at (x, y) counted from the top-left corner of what is drawn into
    private var board:FrameBuffer;

    private function pixel(x:int, y:int):String {
      var at:int = mem_alloc(4);
      OpenGL.readPixels(x, board.height - 1 - y, 1, 1, OpenGL.RGBA, OpenGL.UNSIGNED_BYTE, at);
      var value:int = mem_load_i32(at);
      mem_free(at);
      return (value & 255) + "," + ((value >> 8) & 255) + "," + ((value >> 16) & 255);
    }

    private function expect(label:String, want:*, got:*):void {
      if (want !== got) { throw new Error(label + ": wanted " + want + ", got " + got); }
    }

    private function init():void {
      var fb:FrameBuffer = new FrameBuffer(32, 32);
      board = fb;
      var b:Batcher = new Batcher();
      b.setFrameBuffer(fb);

      // a shader keeps its uniforms, and one of a type it cannot send does not leave an error behind
      var shader:Shader = new Shader(Batcher.VERTEX_SHADER, FRAGMENT);
      shader.setVec4("boost", 0.5, 1, 0, 1);
      b.pushShader(shader);
      b.color(1, 1, 1, 1);
      b.rect(0, 0, 8, 8);
      b.popShader();
      b.clear(new Color(0, 0, 1, 1));
      b.render();
      expect("a uniform set on the shader", "128,255,0", pixel(2, 2));
      expect("no error after using a shader", 0, OpenGL.getError());

      // a shader of the batcher is a batch of its own, the same one joins it, and popping goes back
      var other:Shader = new Shader(Batcher.VERTEX_SHADER, FRAGMENT);
      b.beginFrame();
      b.rect(0, 0, 4, 4);
      b.pushShader(shader);
      b.rect(0, 0, 4, 4);
      b.rect(4, 4, 4, 4);
      b.pushShader(other);
      b.rect(0, 0, 4, 4);
      b.popShader();
      b.rect(0, 0, 4, 4);
      b.popShader();
      b.rect(0, 0, 4, 4);
      expect("batches by shader", 5, b.batchCount);
      expect("the uniforms and attributes it has", "mvp,boost,count:position,texcoord,color,modes", shader.uniformNames.join(",") + ":" + shader.attributeNames.join(","));
      expect("a place for what it has", true, shader.uniformLocation("boost") >= 0 && shader.attributeLocation("color") >= 0);
      expect("and none for what it has not", -1, shader.uniformLocation("nothing"));

      // the clip of a gui window cuts what is drawn after it, and does not outlive the gui
      var g:GUI = new GUI(Font.standard());
      var clip:Command = new Command();
      clip.type = Command.CLIP;
      clip.x = 0;
      clip.y = 0;
      clip.w = 8;
      clip.h = 8;
      var red:Command = new Command();
      red.type = Command.RECT;
      red.x = 0;
      red.y = 0;
      red.w = 32;
      red.h = 32;
      red.color = new Color(1, 0, 0, 1);
      g.commands.push(clip);
      g.commands.push(red);
      b.beginFrame();
      b.clear(new Color(0, 0, 1, 1));
      b.gui(g);
      b.color(0, 1, 0, 1);
      b.rect(24, 24, 8, 8);
      b.render();
      expect("inside the clip", "255,0,0", pixel(4, 4));
      expect("outside the clip", "0,0,255", pixel(20, 20));
      expect("what is drawn after the gui has no clip", "0,255,0", pixel(28, 28));

      // render leaves the scissor off: a plain clear after a render that had a clip clears all of it
      b.beginFrame();
      b.pushScissor(0, 0, 10, 10);
      b.rect(0, 0, 32, 32);
      b.render();
      OpenGL.clearColor(1, 0, 0, 1);
      OpenGL.clear(OpenGL.COLOR_BUFFER_BIT);
      expect("a clear after a render with a clip", "255,0,0", pixel(30, 30));

      // getInteger with a name that has four values does not smash anything
      OpenGL.getInteger(OpenGL.VIEWPORT);
      fb.dispose();
    }

    // a handler that sets another in its place, and uses what it captured after that
    private function frame():void {
      var seen:String = "first";
      Window.setFrameEvent(function():void {
        if (seen != "first") { throw new Error("the captured value was lost"); }
        Window.close();
      });
      if (seen != "first") { throw new Error("the captured value was lost"); }
    }
  }
}
