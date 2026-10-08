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
  import cherry.graphics.font.Font;
  import cherry.math.Rect;
  import cherry.graphics.Color;
  import cherry.graphics.Batcher;
  import cherry.graphics.FrameBuffer;
  import cherry.gui.DockNode;
  import cherry.gui.GUI;
  import cherry.system.Window;

  public class Demo {
    private var gfx:Batcher;
    private var gui:GUI;
    private var clicks:int;
    private var enabled:Boolean = true;
    private var volume:Number = 40;
    private var speed:Number = 1.5;
    private var name:String = "cherry";
    private var log:String = "nothing yet";
    private var laidOut:Boolean;

    public function Demo() {
      Window.open("gui", 960, 540);
      Window.setInitEvent(onInit);
      Window.setFrameEvent(onFrame);
    }

    private function onInit():void {
      gfx = new Batcher();
      gui = new GUI(Font.standard());
      gui.enableDocking(true);
      gui.dockMargin = 8;
    }

    private function layout():void {
      var left:DockNode = gui.dockSplit(gui.dockRoot(), GUI.DOCK_LEFT, 0.28);
      var right:DockNode = gui.dockSplit(gui.dockRoot(), GUI.DOCK_RIGHT, 0.25);
      var bottom:DockNode = gui.dockSplit(right, GUI.DOCK_BOTTOM, 0.4);
      gui.dockWindow("Controls", left);
      gui.dockWindow("Log", right);
      gui.dockWindow("Notes", bottom);
    }

    private function onFrame():void {
      gui.poll();
      gui.begin();
      if (!laidOut) {
        layout();
        laidOut = true;
      }

      if (gui.beginWindow("Controls", 30, 30, 300, 330)) {
        gui.row([-1], 0);
        gui.label("clicked " + clicks + " times");
        if (gui.button("Click me")) {
          clicks += 1;
          log = "button";
        }
        enabled = gui.checkbox("Enabled", enabled);
        gui.row([-1], 0);
        volume = gui.slider("Volume", volume, 0, 100, 1, 0);
        if (gui.changed) { log = "volume " + volume; }
        speed = gui.number("Speed", speed, 0.05, 2);
        name = gui.textbox("Name", name);
        if (gui.submitted) { log = "hello " + name; }

        if (gui.header("Panel")) {
          gui.row([-1], 90);
          gui.beginPanel("list");
          gui.row([-1], 0);
          var i:int = 0;
          while (i < 10) {
            gui.label("line " + i);
            i += 1;
          }
          gui.endPanel();
        }

        if (gui.beginTree("Tree")) {
          gui.label("one");
          if (gui.beginTree("nested")) {
            gui.label("two");
            gui.endTree();
          }
          gui.endTree();
        }
        gui.endWindow();
      }

      if (gui.beginWindow("Log", 360, 30, 260, 120)) {
        gui.text("Last event: " + log + ". Drag a title over the dockspace to dock it, drag a tab out to float it, drag the splitters to resize.");
        gui.endWindow();
      }

      if (gui.beginWindow("Notes", 360, 170, 260, 120)) {
        gui.text("Windows dock as tabs or beside each other.");
        gui.endWindow();
      }

      gui.end();

      gfx.clear();
      var view:Rect = gui.dockCenter();
      gfx.color(0.3, 0.3, 0.3, 1);
      gfx.roundRect(view.x, view.y, view.width, view.height, gui.style.radius, 6);
      gfx.gui(gui);
      FrameBuffer.clear(Color.hex(0x14161f));
      gfx.render();
    }
  }

  public class Main {
    public function Main() {
      new Demo();
    }
  }
}
