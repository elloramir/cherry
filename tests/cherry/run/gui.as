package {
  import cherry.graphics.font.Font;
  import cherry.math.Rect;
  import cherry.gui.Command;
  import cherry.gui.Container;
  import cherry.gui.GUI;
  import cherry.test.Assert;

  public class Main {
    private var gui:GUI;
    private var held:Boolean;
    private var clicks:int;
    private var checked:Boolean;
    private var volume:Number = 50;
    private var name:String = "ab";
    private var submits:int;
    private var expanded:Boolean;
    private var button:Rect;
    private var check:Rect;
    private var slide:Rect;
    private var box:Rect;
    private var more:Rect;

    private function copy(r:Rect):Rect { return new Rect(r.x, r.y, r.width, r.height); }

    private function frame():void {
      gui.begin();
      if (gui.beginWindow("W", 10, 10, 300, 300)) {
        gui.row([-1], 24);
        if (gui.button("Click")) { clicks += 1; }
        button = copy(gui.lastRect);
        checked = gui.checkbox("Check", checked);
        check = copy(gui.lastRect);
        volume = gui.slider("Vol", volume, 0, 100, 1, 0);
        slide = copy(gui.lastRect);
        name = gui.textbox("Name", name);
        if (gui.submitted) { submits += 1; }
        box = copy(gui.lastRect);
        expanded = gui.header("More");
        more = copy(gui.lastRect);
        if (expanded) { gui.label("inside"); }
        gui.endWindow();
      }
      gui.end();
    }

    private function step(x:Number, y:Number, down:Boolean):void {
      if (down && !held) { gui.mouseDown(x, y, GUI.LEFT); held = true; }
      else if (!down && held) { gui.mouseUp(x, y, GUI.LEFT); held = false; }
      else { gui.mouseMove(x, y); }
      frame();
    }

    private function click(r:Rect):void {
      var x:Number = r.x + r.width / 2;
      var y:Number = r.y + r.height / 2;
      step(x, y, false);
      step(x, y, false);
      step(x, y, true);
      step(x, y, false);
    }

    public function Main() {
      gui = new GUI(Font.standard());
      frame();
      frame();
      Assert.isTrue("a frame draws something", gui.commands.length > 0);
      Assert.eq("the first command removes the clip", Command.CLIP, Command(gui.commands[0]).type);
      Assert.isTrue("controls are inside the window", button.x >= 10 && button.y >= 34 && button.width > 100);
      Assert.eq("controls stack down", button.y + button.height + gui.style.spacing, check.y);

      step(500, 500, false);
      Assert.eq("no click without the mouse", 0, clicks);
      click(button);
      Assert.eq("a click on the button", 1, clicks);
      click(button);
      Assert.eq("another click", 2, clicks);

      click(check);
      Assert.isTrue("the check box turns on", checked);
      click(check);
      Assert.isFalse("and off", checked);

      var sx:Number = slide.x + slide.width * 0.25;
      var sy:Number = slide.y + slide.height / 2;
      step(sx, sy, false);
      step(sx, sy, false);
      step(sx, sy, true);
      Assert.isTrue("the slider follows the mouse", Math.abs(volume - 25) <= 1);
      step(slide.x + slide.width * 0.75, sy, true);
      Assert.isTrue("and keeps following while it is held", Math.abs(volume - 75) <= 1);
      step(slide.x + slide.width * 0.75, sy, false);

      var bx:Number = box.x + 20;
      var by:Number = box.y + box.height / 2;
      step(bx, by, false);
      step(bx, by, false);
      step(bx, by, true);
      step(bx, by, false);
      gui.typed("cd");
      frame();
      Assert.eq("typing in a focused text box", "abcd", name);
      gui.keyDown(GUI.KEY_BACKSPACE);
      frame();
      gui.keyUp(GUI.KEY_BACKSPACE);
      Assert.eq("backspace", "abc", name);
      gui.keyDown(GUI.KEY_RETURN);
      frame();
      gui.keyUp(GUI.KEY_RETURN);
      Assert.eq("enter submits", 1, submits);
      gui.typed("x");
      frame();
      Assert.eq("an unfocused text box ignores typing", "abc", name);

      Assert.isFalse("the header starts closed", expanded);
      click(more);
      Assert.isTrue("a click opens the header", expanded);
      click(more);
      Assert.isFalse("and closes it", expanded);

      var win:Container = gui.windowNamed("W");
      var x0:Number = win.rect.x;
      var y0:Number = win.rect.y;
      step(100, 20, false);
      step(100, 20, false);
      step(100, 20, true);
      step(140, 60, true);
      step(140, 60, false);
      Assert.eq("dragging the title moves the window", x0 + 40, win.rect.x);
      Assert.eq("in both directions", y0 + 40, win.rect.y);
    }
  }
}
