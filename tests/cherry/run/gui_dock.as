package {
  import cherry.graphics.font.Font;
  import cherry.math.Rect;
  import cherry.gui.Container;
  import cherry.gui.DockNode;
  import cherry.gui.GUI;
  import cherry.test.Assert;

  public class Main {
    private var gui:GUI;
    private var held:Boolean;
    private var opened:String = "";

    private function frame():void {
      gui.begin();
      gui.dockspace(0, 0, 800, 600);
      opened = "";
      var names:Array = ["A", "B", "C", "F"];
      var i:int = 0;
      while (i < names.length) {
        if (gui.beginWindow(String(names[i]), 300 + i * 20, 300, 200, 120)) {
          opened += String(names[i]);
          gui.label("hello");
          gui.endWindow();
        }
        i += 1;
      }
      gui.end();
    }

    private function step(x:Number, y:Number, down:Boolean):void {
      if (down && !held) { gui.mouseDown(x, y, GUI.LEFT); held = true; }
      else if (!down && held) { gui.mouseUp(x, y, GUI.LEFT); held = false; }
      else { gui.mouseMove(x, y); }
      frame();
    }

    private function press(x:Number, y:Number):void {
      step(x, y, false);
      step(x, y, false);
      step(x, y, true);
    }

    private function rect(title:String):Rect {
      return gui.windowNamed(title).rect;
    }

    public function Main() {
      gui = new GUI(Font.standard());
      gui.enableDocking();
      Assert.isTrue("docking is on", gui.isDocking);
      var tab:Number = gui.style.tabHeight;
      var gap:Number = gui.style.splitterSize;

      var root:DockNode = gui.dockRoot();
      var right:DockNode = gui.dockSplit(root, GUI.DOCK_RIGHT, 0.25);
      gui.dockWindow("A", root);
      gui.dockWindow("B", right);
      frame();
      frame();
      Assert.isTrue("A is docked", gui.isDocked("A"));
      Assert.isFalse("F is free", gui.isDocked("F"));
      Assert.eq("the open windows are drawn", "ABCF", opened);
      Assert.eq("the left region starts at the dockspace", 0, rect("A").x);
      Assert.eq("below its tab strip", tab, rect("A").y);
      Assert.eq("and takes three quarters", Math.round((800 - gap) * 0.75), rect("A").width);
      Assert.eq("the right region follows after the gap", rect("A").width + gap, rect("B").x);
      Assert.eq("up to the edge", 800, rect("B").x + rect("B").width);
      Assert.eq("a docked window fills the height", 600 - tab, rect("A").height);

      var split:Number = rect("A").width + gap / 2;
      press(split, 300);
      var before:Number = rect("A").width;
      step(split + 60, 300, true);
      step(split + 60, 300, false);
      Assert.eq("dragging the splitter resizes the left", before + 60, rect("A").width);
      Assert.eq("and shrinks the right", 800 - rect("B").x, rect("B").width);
      step(split + 60, 300, false);
      step(split + 60, 300, false);
      step(split + 60, 300, false);
      var kept:Number = rect("A").width;
      step(split + 60, 300, false);
      Assert.eq("the splitter stays where it was left", kept, rect("A").width);

      gui.dockWindow("C", root);
      frame();
      Assert.eq("a second window is a tab, and the first stays open", "ABF", opened);
      Assert.eq("the tab shares the region", 2, root.windows.length);

      var bx:Number = rect("B").x + 10;
      var by:Number = tab / 2;
      press(bx, by);
      step(bx, by, false);
      Assert.isTrue("B is still docked after a click", gui.isDocked("B"));
      step(bx, by, false);
      step(bx, by, false);
      press(bx, by);
      step(bx + 30, by + 100, true);
      Assert.isFalse("dragging a tab away undocks the window", gui.isDocked("B"));
      step(bx + 60, by + 200, true);
      Assert.eq("it follows the mouse", bx + 60, rect("B").x + rect("B").width / 2);
      step(bx + 60, by + 200, false);
      Assert.isFalse("dropped outside every target it stays free", gui.isDocked("B"));

      var win:DockNode = gui.dockRoot();
      var guide:Number = tab + 4;
      var cx:Number = win.rect.x + win.rect.width / 2;
      var cy:Number = win.rect.y + win.rect.height / 2;
      press(cx, 250);
      step(cx, 250, true);
      step(cx + 40, 260, true);
      step(cx, cy, true);
      step(cx, cy, false);
      Assert.isFalse("a window not dragged by its title is not docked", gui.isDocked("F"));

      var f:Rect = rect("F");
      press(f.x + 20, f.y + 10);
      step(f.x + 40, f.y + 20, true);
      step(cx, cy, true);
      step(cx, cy, false);
      Assert.isTrue("dropping on the center guide docks it as a tab", gui.isDocked("F"));
      Assert.eq("in the region under the mouse", gui.dockRoot(), win);
      Assert.eq("as a new tab", 3, win.windows.length);
      Assert.eq("and it is the open one", "F", String(gui.windowNamed("F").title));

      var b:Rect = rect("B");
      press(b.x + 20, b.y + 10);
      step(b.x + 40, b.y + 20, true);
      step(8 + guide / 2, 300, true);
      step(8 + guide / 2, 300, false);
      Assert.isTrue("dropping on an outer guide docks it", gui.isDocked("B"));
      Assert.isTrue("the dockspace is split", !gui.dockRoot().isLeaf);
      Assert.eq("the new region is on that side", "B", String(gui.windowNamed("B").title));
      Assert.eq("and holds the window", 1, gui.dockRoot().first.windows.length);
      Assert.eq("it takes a quarter", Math.round((800 - gap) * 0.25), rect("B").width);

      gui.undockWindow("B");
      frame();
      Assert.isTrue("a region left empty goes away", gui.dockRoot().isLeaf);
      Assert.eq("the other keeps the dockspace", win, gui.dockRoot());

      gui.windowNamed("A").open = false;
      frame();
      frame();
      Assert.isFalse("a closed window leaves the dock", gui.isDocked("A"));
      Assert.eq("the tabs left stay", 2, win.windows.length);

      gui = new GUI(Font.standard());
      held = false;
      gui.enableDocking();
      frame();
      Assert.eq("an empty dockspace is all free", 800, gui.dockCenter().width);
      Assert.eq("as tall as the dockspace", 600, gui.dockCenter().height);
      var g:Rect = rect("F");
      press(g.x + 20, g.y + 10);
      step(g.x + 40, g.y + 20, true);
      step(8 + guide / 2, 300, true);
      step(8 + guide / 2, 300, false);
      Assert.isTrue("an empty dockspace takes a window on its edge", gui.isDocked("F"));
      var side:Number = Math.round((800 - gap) * 0.25);
      Assert.eq("the window takes a quarter", side, rect("F").width);
      Assert.eq("the rest stays free", 800 - side - gap, gui.dockCenter().width);
      Assert.eq("beside it", side + gap, gui.dockCenter().x);

      gui = new GUI(Font.standard());
      held = false;
      gui.enableDocking();
      gui.dockWindow("A", gui.dockRoot());
      frame();
      frame();
      Assert.isTrue("a lone window is docked", gui.isDocked("A"));
      press(8, tab / 2);
      step(60, tab / 2 + 100, true);
      Assert.isFalse("a lone docked window can be undocked", gui.isDocked("A"));
      step(500, 450, true);
      step(500, 450, false);
      Assert.isFalse("and stays free when dropped away from the guides", gui.isDocked("A"));
      var a:Rect = rect("A");
      press(a.x + 20, a.y + 10);
      step(a.x + 40, a.y + 20, true);
      step(400, 300, true);
      step(400, 300, false);
      Assert.isTrue("the center guide docks it again", gui.isDocked("A"));
    }
  }
}
