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
**
** This GUI is an adaptation of microui (https://github.com/rxi/microui),
** Copyright (c) 2024 rxi, MIT licensed.
*/

package cherry.gui {
  import cherry.collections.Dictionary;
  import cherry.geom.Rect;
  import cherry.graphics.Color;
  import cherry.graphics.Font;
  import cherry.system.Keyboard;
  import cherry.system.Mouse;
  import cherry.system.Window;

  /**
   * An immediate-mode user interface: every frame the program describes the windows and controls it wants and gets their results back,
   * and the GUI keeps only what it must between frames (which window is on top, where it is, what is scrolled, what has focus).
   * It draws nothing: a frame produces a list of `Command` that `Renderer2D.gui` carries out.
   * It is an adaptation of [microui](https://github.com/rxi/microui) by rxi (MIT).
   *
   * <pre>
   * gui.poll(window);
   * gui.begin();
   * if (gui.beginWindow("Settings", 20, 20, 240, 180)) {
   *   gui.row([120, -1]);
   *   gui.label("volume");
   *   volume = gui.slider("volume", volume, 0, 100, 1, 0);
   *   if (gui.button("Quit")) { quit(); }
   *   gui.endWindow();
   * }
   * gui.end();
   * gfx.gui(gui);
   * </pre>
   *
   * Windows can be docked. `enableDocking(window)` makes an invisible window the size of the program's window, the dockspace, that the
   * windows dock into: a window dragged by its title can be dropped on it as a tab, beside another window or on any of its edges, and the
   * splits between docked windows can be dragged. What no window takes stays free (`dockCenter`) for the program to draw in. A program sets
   * up the first layout with `dockRoot`, `dockSplit` and `dockWindow`.
   *
   * The controls must be inside a window (or a panel inside one). Feed the input with `poll(window)`, or with the `mouse*`, `key*` and
   * `typed` methods when the program has events of its own.
   */
  public class GUI {
    /** Icons for `Command.icon`. */
    public static const ICON_CLOSE:int = 1;
    public static const ICON_CHECK:int = 2;
    public static const ICON_COLLAPSED:int = 3;
    public static const ICON_EXPANDED:int = 4;

    /** Options: how a control looks and acts. */
    public static const ALIGN_CENTER:int = 1;
    public static const ALIGN_RIGHT:int = 2;
    public static const NO_INTERACT:int = 4;
    public static const NO_FRAME:int = 8;
    public static const NO_RESIZE:int = 16;
    public static const NO_SCROLL:int = 32;
    public static const NO_CLOSE:int = 64;
    public static const NO_TITLE:int = 128;
    public static const HOLD_FOCUS:int = 256;
    public static const AUTO_SIZE:int = 512;
    public static const POPUP:int = 1024;
    public static const CLOSED:int = 2048;
    public static const EXPANDED:int = 4096;
    public static const NO_DOCK:int = 8192;

    /** Sides of a dock region, for `dockSplit`; `DOCK_CENTER` adds a tab. */
    public static const DOCK_CENTER:int = 0;
    public static const DOCK_LEFT:int = 1;
    public static const DOCK_RIGHT:int = 2;
    public static const DOCK_TOP:int = 3;
    public static const DOCK_BOTTOM:int = 4;

    /** Mouse buttons. */
    public static const LEFT:int = 1;
    public static const RIGHT:int = 2;
    public static const MIDDLE:int = 4;

    /** Keys the controls understand, for `keyDown` and `keyUp`. */
    public static const KEY_SHIFT:int = 1;
    public static const KEY_CTRL:int = 2;
    public static const KEY_ALT:int = 4;
    public static const KEY_BACKSPACE:int = 8;
    public static const KEY_RETURN:int = 16;

    /** Sizes, spacing and colors. */
    public var style:Style;
    /** The drawing instructions of the last finished frame, bottom window first. */
    public var commands:Array = [];
    /** True when the last control changed its value (checkbox, slider, number, textbox). */
    public var changed:Boolean;
    /** True when the last textbox was confirmed with Enter. */
    public var submitted:Boolean;
    /** The rectangle given to the last control. */
    public var lastRect:Rect = new Rect();
    /** Space kept free around the dockspace that follows the window (for a menu bar, say). */
    public var dockMargin:Number = 0;

    private var mouseX:Number;
    private var mouseY:Number;
    private var lastMouseX:Number;
    private var lastMouseY:Number;
    private var deltaX:Number;
    private var deltaY:Number;
    private var wheelX:Number;
    private var wheelY:Number;
    private var buttons:int;
    private var pressed:int;
    private var keys:int;
    private var keysPressed:int;
    private var typedText:String = "";
    private var hover:int;
    private var focus:int;
    private var lastId:int;
    private var updatedFocus:Boolean;
    private var hoverRoot:Container;
    private var nextHoverRoot:Container;
    private var scrollTarget:Container;
    private var lastZ:int;
    private var idStack:Array = [];
    private var containerStack:Array = [];
    private var layoutStack:Array = [];
    private var clipStack:Array = [];
    private var roots:Array = [];
    private var containers:Dictionary = new Dictionary();
    private var trees:Dictionary = new Dictionary();
    private var down:Array = [];
    private var unclipped:Rect = new Rect(0, 0, 16777216, 16777216);
    private var dock:Dock = new Dock();
    private var dockOn:Boolean;
    private var host:Window;
    private var dockActive:Boolean;
    private var dockArea:Rect = new Rect();
    private var dockCnt:Container = new Container();
    private var dropCnt:Container = new Container();
    private var dragId:int;
    private var pressX:Number;
    private var pressY:Number;
    private var undockId:int;
    private var dropNode:DockNode;
    private var dropZone:int;
    private var dropEdge:Boolean;
    private var dropRect:Rect;

    public function GUI(font:Font) {
      style = new Style(font);
      dockCnt.zindex = -1;
      dropCnt.zindex = 2147483647;
    }

    // input

    /** The mouse is at (x, y). */
    public function mouseMove(x:Number, y:Number):void {
      mouseX = x;
      mouseY = y;
    }

    /** A mouse button (LEFT, RIGHT or MIDDLE) went down at (x, y). */
    public function mouseDown(x:Number, y:Number, button:int):void {
      mouseMove(x, y);
      buttons = buttons | button;
      pressed = pressed | button;
    }

    /** A mouse button went up at (x, y). */
    public function mouseUp(x:Number, y:Number, button:int):void {
      mouseMove(x, y);
      buttons = buttons & ~button;
    }

    /** The wheel turned. */
    public function scroll(dx:Number, dy:Number):void {
      wheelX += dx;
      wheelY += dy;
    }

    /** A key (KEY_*) went down. */
    public function keyDown(key:int):void {
      keys = keys | key;
      keysPressed = keysPressed | key;
    }

    /** A key (KEY_*) went up. */
    public function keyUp(key:int):void {
      keys = keys & ~key;
    }

    /** Text was typed. */
    public function typed(text:String):void {
      typedText += text;
    }

    /** Reads the mouse and the keyboard of a window; call it once per frame, before `begin`. */
    public function poll(window:Window):void {
      var pointer:Mouse = window.mouse;
      var board:Keyboard = window.keyboard;
      var x:Number = pointer.x;
      var y:Number = pointer.y;
      var b:int = 0;
      var i:int = 0;
      while (i < 3) {
        var mask:int = 1 << i;
        var held:Boolean = pointer.isDown(i);
        if (held && (buttons & mask) == 0) { mouseDown(x, y, mask); }
        else if (!held && (buttons & mask) != 0) { mouseUp(x, y, mask); }
        i += 1;
      }
      mouseMove(x, y);
      scroll(-pointer.wheelX * 30, -pointer.wheelY * 30);
      pollKey(board, Keyboard.SHIFT, KEY_SHIFT);
      pollKey(board, Keyboard.CONTROL, KEY_CTRL);
      pollKey(board, Keyboard.ALT, KEY_ALT);
      pollKey(board, Keyboard.BACKSPACE, KEY_BACKSPACE);
      pollKey(board, Keyboard.ENTER, KEY_RETURN);
      var shift:Boolean = board.isDown(Keyboard.SHIFT);
      var code:int = 32;
      while (code < 127) {
        var now:Boolean = board.isDown(code);
        var was:Boolean = down[code] == true;
        if (now && !was) {
          var ch:String = printable(code, shift);
          if (ch != "") { typed(ch); }
        }
        down[code] = now;
        code += 1;
      }
    }

    // frame

    /** Starts a frame. */
    public function begin():void {
      roots = [];
      scrollTarget = null;
      dockActive = false;
      hoverRoot = nextHoverRoot;
      nextHoverRoot = null;
      deltaX = mouseX - lastMouseX;
      deltaY = mouseY - lastMouseY;
      if (dockOn && host != null) {
        var m:Number = dockMargin;
        dockspace(m, m, host.width() - m * 2, host.height() - m * 2);
      }
    }

    /** Ends the frame and builds `commands`. */
    public function end():void {
      if (containerStack.length != 0) { throw new Error("a window or panel was not ended"); }
      if (layoutStack.length != 0 || idStack.length != 0 || clipStack.length != 0) { throw new Error("the frame is not balanced"); }
      if (scrollTarget != null) {
        scrollTarget.scrollX += wheelX;
        scrollTarget.scrollY += wheelY;
      }
      if (!updatedFocus) { focus = 0; }
      updatedFocus = false;
      if (pressed != 0 && nextHoverRoot != null && nextHoverRoot.zindex < lastZ && nextHoverRoot.zindex > 0) {
        bringToFront(nextHoverRoot);
      }
      keysPressed = 0;
      typedText = "";
      pressed = 0;
      wheelX = 0;
      wheelY = 0;
      lastMouseX = mouseX;
      lastMouseY = mouseY;
      var i:int = 1;
      while (i < roots.length) {
        var c:Container = Container(roots[i]);
        var j:int = i - 1;
        while (j >= 0 && Container(roots[j]).zindex > c.zindex) {
          roots[j + 1] = roots[j];
          j -= 1;
        }
        roots[j + 1] = c;
        i += 1;
      }
      var out:Array = [];
      i = 0;
      while (i < roots.length) {
        var list:Array = Container(roots[i]).commands;
        var k:int = 0;
        while (k < list.length) {
          out.push(list[k]);
          k += 1;
        }
        i += 1;
      }
      commands = out;
    }

    // ids

    /** The id of `name` inside the current id scope; two controls with the same label share an id, so scope them with `pushId`. */
    public function getId(name:String):int {
      lastId = hashId(idStack.length > 0 ? int(idStack[idStack.length - 1]) : 2166136, name);
      return lastId;
    }

    /** Starts an id scope. */
    public function pushId(name:String):void {
      idStack.push(getId(name));
    }

    /** Ends an id scope. */
    public function popId():void {
      idStack.pop();
    }

    // layout

    /** The next controls go in a row of cells of these widths (0 is the default width, negative is what is left minus that), `height` tall. */
    public function row(widths:Array, height:Number = 0):void {
      var l:Layout = layout();
      l.widths = widths;
      l.items = widths.length;
      l.positionX = l.indent;
      l.positionY = l.nextRow;
      l.sizeH = height;
      l.itemIndex = 0;
    }

    /** Width of the cells that follow when a row has one cell. */
    public function width(w:Number):void { layout().sizeW = w; }

    /** Height of the rows that follow. */
    public function height(h:Number):void { layout().sizeH = h; }

    /** Starts a column inside the current cell; the controls that follow stack up inside it. */
    public function beginColumn():void {
      pushLayout(next(), 0, 0);
    }

    /** Ends a column. */
    public function endColumn():void {
      var b:Layout = Layout(layoutStack.pop());
      var a:Layout = layout();
      a.positionX = Math.max(a.positionX, b.positionX + b.body.x - a.body.x);
      a.nextRow = Math.max(a.nextRow, b.nextRow + b.body.y - a.body.y);
      a.maxX = Math.max(a.maxX, b.maxX);
      a.maxY = Math.max(a.maxY, b.maxY);
    }

    /** The next control goes in this rectangle, relative to the container or (when `relative` is false) to the window. */
    public function setNext(x:Number, y:Number, w:Number, h:Number, relative:Boolean = false):void {
      var l:Layout = layout();
      l.next = new Rect(x, y, w, h);
      l.hasNext = true;
      l.nextRelative = relative;
    }

    /** The rectangle for the next control. */
    public function next():Rect {
      var l:Layout = layout();
      var res:Rect;
      if (l.hasNext) {
        l.hasNext = false;
        res = new Rect(l.next.x, l.next.y, l.next.width, l.next.height);
        if (!l.nextRelative) {
          lastRect = res;
          return res;
        }
      } else {
        if (l.itemIndex == l.items) { row(l.widths, l.sizeH); }
        res = new Rect(l.positionX, l.positionY, l.items > 0 ? Number(l.widths[l.itemIndex]) : l.sizeW, l.sizeH);
        if (res.width == 0) { res.width = style.controlWidth + style.padding * 2; }
        if (res.height == 0) { res.height = style.textHeight + style.padding * 2; }
        if (res.width < 0) { res.width += l.body.width - res.x + 1; }
        if (res.height < 0) { res.height += l.body.height - res.y + 1; }
        l.itemIndex += 1;
      }
      l.positionX += res.width + style.spacing;
      l.nextRow = Math.max(l.nextRow, res.y + res.height + style.spacing);
      res.x += l.body.x;
      res.y += l.body.y;
      l.maxX = Math.max(l.maxX, res.x + res.width);
      l.maxY = Math.max(l.maxY, res.y + res.height);
      lastRect = res;
      return res;
    }

    // drawing helpers (also for custom controls)

    /** A filled rectangle, with rounded corners when `radius` is above 0. */
    public function drawRect(r:Rect, color:Color, radius:Number = 0):void {
      var c:Rect = intersect(r, clipRect());
      if (c.width > 0 && c.height > 0) {
        var cmd:Command = new Command();
        cmd.type = Command.RECT;
        cmd.x = c.x;
        cmd.y = c.y;
        cmd.w = c.width;
        cmd.h = c.height;
        cmd.color = color;
        cmd.radius = c.width == r.width && c.height == r.height ? radius : 0;
        add(cmd);
      }
    }

    /** A rectangle's outline, 1 pixel wide, outside the rectangle. */
    public function drawBox(r:Rect, color:Color):void {
      drawRect(new Rect(r.x + 1, r.y, r.width - 2, 1), color);
      drawRect(new Rect(r.x + 1, r.y + r.height - 1, r.width - 2, 1), color);
      drawRect(new Rect(r.x, r.y, 1, r.height), color);
      drawRect(new Rect(r.x + r.width - 1, r.y, 1, r.height), color);
    }

    /** Text with its top-left corner at (x, y). */
    public function drawText(text:String, x:Number, y:Number, color:Color):void {
      var w:Number = style.textWidth(text);
      var h:Number = style.textHeight;
      var visible:int = checkClip(new Rect(x, y, w, h));
      if (visible == 0) { return; }
      if (visible == 2) { setClip(clipRect()); }
      var cmd:Command = new Command();
      cmd.type = Command.TEXT;
      cmd.x = x;
      cmd.y = y;
      cmd.color = color;
      cmd.text = text;
      cmd.font = style.font;
      cmd.scale = style.textScale;
      add(cmd);
      if (visible == 2) { setClip(unclipped); }
    }

    /** An icon (`ICON_*`) fitted in a rectangle. */
    public function drawIcon(icon:int, r:Rect, color:Color):void {
      var visible:int = checkClip(r);
      if (visible == 0) { return; }
      if (visible == 2) { setClip(clipRect()); }
      var cmd:Command = new Command();
      cmd.type = Command.ICON;
      cmd.icon = icon;
      cmd.x = r.x;
      cmd.y = r.y;
      cmd.w = r.width;
      cmd.h = r.height;
      cmd.color = color;
      add(cmd);
      if (visible == 2) { setClip(unclipped); }
    }

    /** Fills a control's rectangle with a color slot (`Style.BUTTON`, `Style.BASE`, ...), lighter when hovered, lighter again when focused. */
    public function drawControlFrame(id:int, r:Rect, slot:int, opt:int = 0):void {
      if ((opt & NO_FRAME) != 0) { return; }
      drawFrame(r, slot + (focus == id ? 2 : hover == id ? 1 : 0));
    }

    /** Text inside a control's rectangle, aligned by `opt`. */
    public function drawControlText(text:String, r:Rect, slot:int, opt:int = 0):void {
      var tw:Number = style.textWidth(text);
      pushClip(r);
      var y:Number = r.y + (r.height - style.textHeight) / 2;
      var x:Number = (opt & ALIGN_CENTER) != 0 ? r.x + (r.width - tw) / 2 : (opt & ALIGN_RIGHT) != 0 ? r.x + r.width - tw - style.padding : r.x + style.padding;
      drawText(text, x, y, Color(style.colors[slot]));
      popClip();
    }

    /** True when the mouse is over the rectangle (and over this window, inside the clip). */
    public function mouseOver(r:Rect):Boolean {
      return contains(r, mouseX, mouseY) && contains(clipRect(), mouseX, mouseY) && inHoverRoot();
    }

    /** Hover and focus bookkeeping for a control with its own id and rectangle. */
    public function updateControl(id:int, r:Rect, opt:int = 0):void {
      var over:Boolean = mouseOver(r);
      if (focus == id) { updatedFocus = true; }
      if ((opt & NO_INTERACT) != 0) { return; }
      if (over && buttons == 0) { hover = id; }
      if (focus == id) {
        if (pressed != 0 && !over) { setFocus(0); }
        if (buttons == 0 && (opt & HOLD_FOCUS) == 0) { setFocus(0); }
      }
      if (hover == id) {
        if (pressed != 0) { setFocus(id); }
        else if (!over) { hover = 0; }
      }
    }

    /** Gives the focus to a control (0 for none). */
    public function setFocus(id:int):void {
      focus = id;
      updatedFocus = true;
    }

    /** True when the control has the focus. */
    public function hasFocus(id:int):Boolean { return focus == id; }

    /** True when the mouse is over the control. */
    public function isHover(id:int):Boolean { return hover == id; }

    // controls

    /** A line of text. */
    public function label(text:String):void {
      drawControlText(text, next(), Style.TEXT, 0);
    }

    /** A paragraph, wrapped to the width of the container. */
    public function text(text:String):void {
      var f:Font = style.font;
      var lines:Array = text.split("\n");
      var i:int = 0;
      row([-1], style.textHeight);
      while (i < lines.length) {
        var words:Array = String(lines[i]).split(" ");
        var cur:String = "";
        var w:int = 0;
        while (w < words.length) {
          var word:String = String(words[w]);
          var joined:String = cur == "" ? word : cur + " " + word;
          var r:Rect = layout().body;
          var room:Number = r.width - layout().indent - style.padding * 2;
          if (cur != "" && style.textWidth(joined) > room) {
            drawControlText(cur, next(), Style.TEXT, 0);
            cur = word;
          } else {
            cur = joined;
          }
          w += 1;
        }
        drawControlText(cur, next(), Style.TEXT, 0);
        i += 1;
      }
    }

    /** A button; true on the frame it is clicked. */
    public function button(label:String, opt:int = 1):Boolean {
      var id:int = getId(label);
      var r:Rect = next();
      updateControl(id, r, opt);
      var clicked:Boolean = pressed == LEFT && focus == id;
      drawControlFrame(id, r, Style.BUTTON, opt);
      drawControlText(label, r, Style.TEXT, opt);
      return clicked;
    }

    /** A check box; returns the new state. */
    public function checkbox(label:String, state:Boolean):Boolean {
      var id:int = getId(label);
      var r:Rect = next();
      var box:Rect = new Rect(r.x, r.y, r.height, r.height);
      updateControl(id, r, 0);
      changed = false;
      if (pressed == LEFT && focus == id) {
        changed = true;
        state = !state;
      }
      drawControlFrame(id, box, Style.BASE, 0);
      if (state) {
        drawRect(inset(box, 2, 2), Color(style.colors[hover == id ? Style.ACCENT_HOVER : Style.ACCENT]), style.radius - 1);
        drawIcon(ICON_CHECK, box, Color(style.colors[Style.BORDER]));
      }
      drawControlText(label, new Rect(r.x + box.width, r.y, r.width - box.width, r.height), Style.TEXT, 0);
      return state;
    }

    /** A slider between `low` and `high`, `step` apart when it is not 0; the text shows the label and the value with `digits` decimals. */
    public function slider(label:String, value:Number, low:Number, high:Number, step:Number = 0, digits:int = 2, opt:int = 1):Number {
      var id:int = getId(label);
      var base:Rect = next();
      var old:Number = value;
      updateControl(id, base, opt);
      if (focus == id && buttons == LEFT) {
        var v:Number = low + (mouseX - base.x) * (high - low) / base.width;
        if (step != 0) { v = Math.floor((v + step / 2) / step) * step; }
        value = Math.max(low, Math.min(high, v));
      }
      changed = value != old;
      drawControlFrame(id, base, Style.BASE, opt);
      var w:Number = style.thumbSize;
      var x:Number = high == low ? 0 : (value - low) * (base.width - w) / (high - low);
      if ((opt & NO_FRAME) == 0) {
        pushClip(base);
        drawRect(new Rect(base.x, base.y, x + w, base.height), Color(style.colors[focus == id || hover == id ? Style.ACCENT_HOVER : Style.ACCENT]), style.radius);
        popClip();
      }
      drawControlText(label + ": " + value.toFixed(digits), base, Style.TEXT, opt);
      return value;
    }

    /** A number changed by dragging sideways, `step` per pixel; the text shows the label and the value. */
    public function number(label:String, value:Number, step:Number = 1, digits:int = 2, opt:int = 1):Number {
      var id:int = getId(label);
      var base:Rect = next();
      var old:Number = value;
      updateControl(id, base, opt);
      if (focus == id && buttons == LEFT) { value += deltaX * step; }
      changed = value != old;
      drawControlFrame(id, base, Style.BASE, opt);
      drawControlText(label + ": " + value.toFixed(digits), base, Style.TEXT, opt);
      return value;
    }

    /** A text box; returns the text, edited when it has the focus. `submitted` is true when Enter was pressed. */
    public function textbox(label:String, text:String, opt:int = 0):String {
      var id:int = getId(label);
      var r:Rect = next();
      updateControl(id, r, opt | HOLD_FOCUS);
      changed = false;
      submitted = false;
      if (focus == id) {
        if (typedText.length > 0) {
          text += typedText;
          changed = true;
        }
        if ((keysPressed & KEY_BACKSPACE) != 0 && text.length > 0) {
          var cut:int = text.length - 1;
          while (cut > 0 && (text.charCodeAt(cut) & 192) == 128) { cut -= 1; }
          text = text.substr(0, cut);
          changed = true;
        }
        if ((keysPressed & KEY_RETURN) != 0) {
          setFocus(0);
          submitted = true;
        }
      }
      drawControlFrame(id, r, Style.BASE, opt);
      if (focus == id) {
        var tw:Number = style.textWidth(text);
        var th:Number = style.textHeight;
        var ofx:Number = Math.min(r.width - style.padding - 1 - tw, 0);
        var caretX:Number = r.x + style.padding + tw + ofx;
        pushClip(r);
        drawText(text, r.x + style.padding + ofx, r.y + (r.height - th) / 2, Color(style.colors[Style.TEXT]));
        drawRect(new Rect(caretX, r.y + (r.height - th) / 2, 1, th), Color(style.colors[Style.TEXT]));
        popClip();
      } else {
        drawControlText(text, r, Style.TEXT, opt);
      }
      return text;
    }

    /** A header that opens and closes what follows; true while it is open. */
    public function header(label:String, opt:int = 0):Boolean {
      return headerAt(label, false, opt);
    }

    /** Like `header`, and what follows is indented; when it returns true, end it with `endTree`. */
    public function beginTree(label:String, opt:int = 0):Boolean {
      var open:Boolean = headerAt(label, true, opt);
      if (open) {
        layout().indent += style.indent;
        idStack.push(lastId);
      }
      return open;
    }

    /** Ends a tree opened by `beginTree`. */
    public function endTree():void {
      layout().indent -= style.indent;
      popId();
    }

    // containers

    /**
     * A window. Returns true while it is open, and then the controls follow and `endWindow` must be called. Its place and size are
     * (x, y, w, h) the first time; after that the user moves and resizes it.
     */
    public function beginWindow(title:String, x:Number, y:Number, w:Number, h:Number, opt:int = 0):Boolean {
      var id:int = getId(title);
      var cnt:Container = container(id, opt);
      if (cnt == null || !cnt.open) { return false; }
      cnt.title = title;
      cnt.options = opt;
      if (cnt.rect.width == 0) { cnt.rect = new Rect(x, y, w, h); }
      var node:DockNode = dockActive && (opt & (POPUP | NO_DOCK)) == 0 ? dock.find(id) : null;
      if (node != null) {
        if (!cnt.docked) {
          cnt.floating = copy(cnt.rect);
          cnt.docked = true;
        }
        if (node.active != id) { return false; }
        cnt.rect = dockBody(node);
        cnt.zindex = 0;
        opt = (opt | NO_TITLE | NO_RESIZE | NO_CLOSE) & ~AUTO_SIZE;
      } else if (cnt.docked && dockActive) {
        cnt.docked = false;
        cnt.rect = copy(cnt.floating);
      }
      idStack.push(id);
      beginRoot(cnt);
      var rect:Rect = cnt.rect;
      var body:Rect = new Rect(rect.x, rect.y, rect.width, rect.height);
      if (node != null) {
        if ((opt & NO_FRAME) == 0) {
          var fill:Color = Color(style.colors[Style.WINDOW_BG]);
          drawRect(rect, fill, style.radius);
          drawRect(new Rect(rect.x, rect.y, rect.width, style.radius), fill);
        }
      } else if ((opt & NO_FRAME) == 0) {
        drawFrame(rect, Style.WINDOW_BG);
      }
      if ((opt & NO_TITLE) == 0) {
        var tr:Rect = new Rect(rect.x, rect.y, rect.width, style.titleHeight);
        drawFrame(tr, Style.TITLE_BG);
        var titleId:int = getId("!title");
        updateControl(titleId, tr, opt);
        drawControlText(title, tr, Style.TITLE_TEXT, opt);
        if (titleId == focus && buttons == LEFT) {
          cnt.rect.x += deltaX;
          cnt.rect.y += deltaY;
          if (dockActive && (opt & NO_DOCK) == 0 && (deltaX != 0 || deltaY != 0)) { dragId = id; }
        }
        body.y += tr.height;
        body.height -= tr.height;
        if ((opt & NO_CLOSE) == 0) {
          var closeId:int = getId("!close");
          var cr:Rect = new Rect(tr.x + tr.width - tr.height, tr.y, tr.height, tr.height);
          tr.width -= cr.width;
          drawIcon(ICON_CLOSE, cr, Color(style.colors[Style.TITLE_TEXT]));
          updateControl(closeId, cr, opt);
          if (pressed == LEFT && closeId == focus) { cnt.open = false; }
        }
      }
      pushBody(cnt, body, opt);
      if ((opt & NO_RESIZE) == 0) {
        var sz:Number = style.titleHeight;
        var resizeId:int = getId("!resize");
        var rr:Rect = new Rect(rect.x + rect.width - sz, rect.y + rect.height - sz, sz, sz);
        updateControl(resizeId, rr, opt);
        if (resizeId == focus && buttons == LEFT) {
          cnt.rect.width = Math.max(96, cnt.rect.width + deltaX);
          cnt.rect.height = Math.max(64, cnt.rect.height + deltaY);
        }
      }
      if ((opt & AUTO_SIZE) != 0) {
        var lb:Rect = layout().body;
        cnt.rect.width = cnt.contentWidth + (cnt.rect.width - lb.width);
        cnt.rect.height = cnt.contentHeight + (cnt.rect.height - lb.height);
      }
      if ((opt & POPUP) != 0 && pressed != 0 && hoverRoot != cnt) { cnt.open = false; }
      pushClip(cnt.body);
      return true;
    }

    /** Ends a window. */
    public function endWindow():void {
      popClip();
      popClip();
      popContainer();
    }

    /** Opens the popup `name` at the mouse; show it with `beginPopup`. */
    public function openPopup(name:String):void {
      var cnt:Container = container(getId(name), 0);
      nextHoverRoot = cnt;
      hoverRoot = cnt;
      cnt.rect = new Rect(mouseX, mouseY, 1, 1);
      cnt.open = true;
      bringToFront(cnt);
    }

    /** A popup; true while it is open, and then `endPopup` must be called. */
    public function beginPopup(name:String):Boolean {
      return beginWindow(name, 0, 0, 0, 0, POPUP | AUTO_SIZE | NO_RESIZE | NO_SCROLL | NO_TITLE | CLOSED);
    }

    /** Ends a popup. */
    public function endPopup():void {
      endWindow();
    }

    /** A scrolling region inside the window, one cell big; end it with `endPanel`. */
    public function beginPanel(name:String, opt:int = 0):void {
      pushId(name);
      var cnt:Container = container(lastId, opt);
      cnt.rect = next();
      if ((opt & NO_FRAME) == 0) { drawFrame(cnt.rect, Style.PANEL_BG); }
      containerStack.push(cnt);
      pushBody(cnt, cnt.rect, opt);
      pushClip(cnt.body);
    }

    /** Ends a panel. */
    public function endPanel():void {
      popClip();
      popContainer();
    }

    /** Puts a window in front of the others. */
    public function bringToFront(cnt:Container):void {
      lastZ += 1;
      cnt.zindex = lastZ;
    }

    /** The window named `name` of the current id scope (made if it did not exist). */
    public function windowNamed(name:String):Container {
      return container(getId(name), 0);
    }

    // docking

    /**
     * Turns docking on. With a `window`, the dockspace is that window's whole area (less `dockMargin`) and follows its size, and nothing
     * else has to be called; without one, call `dockspace` every frame.
     */
    public function enableDocking(window:Window = null):void {
      dockOn = true;
      host = window;
      dockRoot();
    }

    /** Turns docking off: windows are free, and docked ones keep the place they have. */
    public function disableDocking():void {
      dockOn = false;
      host = null;
    }

    /** True while docking is on. */
    public function get docking():Boolean { return dockOn; }

    /**
     * The area where windows dock, (x, y, w, h) in the window of the program, for when `enableDocking` was not given a window. Call it every
     * frame, after `begin` and before the windows; it draws the tabs and the splitters, and while a window is dragged it shows where the
     * window would go.
     */
    public function dockspace(x:Number, y:Number, w:Number, h:Number):void {
      if (!dockOn || dockActive) { return; }
      dockActive = true;
      dockArea = new Rect(x, y, w, h);
      var ids:Array = dock.ids();
      var i:int = 0;
      while (i < ids.length) {
        var c:Container = Container(containers.get(int(ids[i])));
        if (!c.open) { undock(c.id); }
        i += 1;
      }
      dockRelease();
      dock.layout(dockArea, style.splitterSize, style.dockMin);
      dockCnt.rect = dockArea;
      beginRoot(dockCnt);
      idStack.push(getId("!dock"));
      if (dock.root != null) { dockNode(dock.root); }
      idStack.pop();
      endRoot();
      if (undockId != 0) {
        // the title drag of this frame adds the mouse delta once more
        var out:Container = Container(containers.get(undockId));
        undock(undockId);
        out.rect.x = mouseX - deltaX - out.rect.width / 2;
        out.rect.y = mouseY - deltaY - style.titleHeight / 2;
        bringToFront(out);
        setFocus(hashId(undockId, "!title"));
        dragId = undockId;
        undockId = 0;
      }
      dockDrag();
    }

    /** The region that fills the dockspace (made, empty, the first time). */
    public function dockRoot():DockNode {
      if (dock.root == null) { dock.root = dock.create(); }
      return dock.root;
    }

    /** The area no docked window takes, the first empty region, for the program to draw in; empty when there is none. */
    public function dockCenter():Rect {
      var n:DockNode = dock.hole();
      return n == null ? new Rect() : copy(n.rect);
    }

    /**
     * Splits the region `node` and returns the new empty leaf on `side` (`DOCK_LEFT`, `DOCK_RIGHT`, `DOCK_TOP` or `DOCK_BOTTOM`), which takes
     * `ratio` of the space. `node` keeps what it held.
     */
    public function dockSplit(node:DockNode, side:int, ratio:Number = 0.5):DockNode {
      return dock.split(node, side, ratio);
    }

    /** Puts the window `title` in the leaf `node` as a tab, taking it out of the region it was in. */
    public function dockWindow(title:String, node:DockNode):void {
      var id:int = getId(title);
      var cnt:Container = container(id, 0);
      cnt.title = title;
      dock.add(node, id);
    }

    /** Takes the window `title` out of the dock; it goes back to where it was before it was docked. */
    public function undockWindow(title:String):void {
      undock(getId(title));
    }

    /** True when the window `title` is docked. */
    public function isDocked(title:String):Boolean {
      return dock.find(getId(title)) != null;
    }

    // internals

    private function hashId(seed:int, name:String):int {
      var h:int = seed;
      var i:int = 0;
      while (i < name.length) {
        h = (h * 31 + name.charCodeAt(i)) & 2147483647;
        i += 1;
      }
      return h;
    }

    private function copy(r:Rect):Rect {
      return new Rect(r.x, r.y, r.width, r.height);
    }

    private function pollKey(board:Keyboard, code:int, flag:int):void {
      var now:Boolean = board.isDown(code);
      var was:Boolean = (keys & flag) != 0;
      if (now && !was) { keyDown(flag); }
      else if (!now && was) { keyUp(flag); }
    }

    private function printable(code:int, shift:Boolean):String {
      if (code >= 65 && code <= 90) { return String.fromCharCode(shift ? code : code + 32); }
      if (code >= 48 && code <= 57) {
        return shift ? ")!@#$%^&*(".charAt(code - 48) : String.fromCharCode(code);
      }
      if (code == 32) { return " "; }
      if (code == 189) { return shift ? "_" : "-"; }
      if (code == 187) { return shift ? "+" : "="; }
      if (code == 190) { return shift ? ">" : "."; }
      if (code == 188) { return shift ? "<" : ","; }
      if (code == 191) { return shift ? "?" : "/"; }
      return "";
    }

    private function layout():Layout {
      if (layoutStack.length == 0) { throw new Error("controls must be inside a window"); }
      return Layout(layoutStack[layoutStack.length - 1]);
    }

    private function pushLayout(body:Rect, sx:Number, sy:Number):void {
      var l:Layout = new Layout();
      l.body = new Rect(body.x - sx, body.y - sy, body.width, body.height);
      l.maxX = -16777216;
      l.maxY = -16777216;
      layoutStack.push(l);
      row([0], 0);
    }

    private function currentRoot():Container {
      var i:int = containerStack.length - 1;
      while (i >= 0) {
        var c:Container = Container(containerStack[i]);
        if (c.root) { return c; }
        i -= 1;
      }
      throw new Error("controls must be inside a window");
    }

    private function add(cmd:Command):void {
      currentRoot().commands.push(cmd);
    }

    private function container(id:int, opt:int):Container {
      if (containers.has(id)) {
        var c:Container = containers.get(id);
        if (c.open || (opt & CLOSED) == 0) { return c; }
        return null;
      }
      if ((opt & CLOSED) != 0) { return null; }
      var fresh:Container = new Container();
      fresh.id = id;
      fresh.open = true;
      containers.set(id, fresh);
      bringToFront(fresh);
      return fresh;
    }

    private function beginRoot(cnt:Container):void {
      containerStack.push(cnt);
      roots.push(cnt);
      cnt.root = true;
      cnt.commands = [];
      if (contains(cnt.rect, mouseX, mouseY) && (nextHoverRoot == null || cnt.zindex > nextHoverRoot.zindex)) { nextHoverRoot = cnt; }
      clipStack.push(unclipped);
      setClip(unclipped);
    }

    private function endRoot():void {
      containerStack.pop();
      clipStack.pop();
    }

    private function undock(id:int):void {
      dock.remove(id);
      if (!containers.has(id)) { return; }
      var c:Container = Container(containers.get(id));
      if (!c.docked) { return; }
      c.docked = false;
      c.rect = copy(c.floating);
    }

    private function dockBody(n:DockNode):Rect {
      var r:Rect = n.rect;
      return new Rect(r.x, r.y + style.tabHeight, r.width, r.height - style.tabHeight);
    }

    private function dockNode(n:DockNode):void {
      if (!n.leaf) {
        dockSplitter(n);
        dockNode(n.first);
        dockNode(n.second);
        return;
      }
      dockLeaf(n);
    }

    private function dockSplitter(n:DockNode):void {
      var r:Rect = dock.gap(n, style.splitterSize);
      var id:int = getId("!split" + n.id);
      updateControl(id, r, 0);
      if (focus == id && buttons == LEFT) {
        var a:Rect = n.rect;
        var span:Number = Math.max((n.columns ? a.width : a.height) - style.splitterSize, 1);
        n.ratio = ((n.columns ? mouseX - a.x : mouseY - a.y) - style.splitterSize / 2) / span;
      }
      if (focus == id || hover == id) { drawRect(r, Color(style.colors[Style.ACCENT]), 2); }
    }

    private function dockLeaf(n:DockNode):void {
      var r:Rect = n.rect;
      var count:int = n.windows.length;
      if (count == 0) { return; }
      drawFrame(new Rect(r.x, r.y, r.width, style.tabHeight), Style.TITLE_BG);
      var widths:Array = [];
      var total:Number = 0;
      var i:int = 0;
      while (i < count) {
        var c:Container = Container(containers.get(int(n.windows[i])));
        var tw:Number = style.textWidth(c.title) + style.padding * 2 + ((c.options & NO_CLOSE) == 0 ? style.tabHeight - 12 + style.padding : 0);
        widths.push(tw);
        total += tw;
        i += 1;
      }
      var scale:Number = total > r.width ? r.width / total : 1;
      var x:Number = r.x;
      i = 0;
      while (i < count) {
        var w:Number = Number(widths[i]) * scale;
        dockTab(n, Container(containers.get(int(n.windows[i]))), new Rect(x, r.y, w, style.tabHeight));
        x += w;
        i += 1;
      }
    }

    private function dockTab(n:DockNode, cnt:Container, tab:Rect):void {
      var id:int = getId("!tab" + cnt.id);
      var active:Boolean = n.active == cnt.id;
      var closable:Boolean = (cnt.options & NO_CLOSE) == 0;
      var size:Number = style.tabHeight - 12;
      var cr:Rect = new Rect(tab.x + tab.width - style.padding - size, tab.y + (tab.height - size) / 2, size, size);
      var cid:int = getId("!tabx" + cnt.id);
      updateControl(id, tab, 0);
      if (closable) { updateControl(cid, cr, 0); }
      if (pressed == LEFT && focus == id) {
        n.active = cnt.id;
        pressX = mouseX;
        pressY = mouseY;
      }
      if (focus == id && buttons == LEFT && (Math.abs(mouseX - pressX) > 6 || Math.abs(mouseY - pressY) > 6)) { undockId = cnt.id; }
      if (closable && pressed == LEFT && focus == cid) { cnt.open = false; }
      var lit:Boolean = hover == id || hover == cid;
      var inner:Rect = new Rect(tab.x + 2, tab.y + 4, tab.width - 4, tab.height - 4);
      if (active) {
        var fill:Color = Color(style.colors[Style.WINDOW_BG]);
        drawRect(inner, fill, style.radius);
        drawRect(new Rect(inner.x, inner.y + inner.height - style.radius, inner.width, style.radius), fill);
      } else if (lit) {
        drawRect(new Rect(inner.x, inner.y, inner.width, inner.height - 4), Color(style.colors[Style.BUTTON]), style.radius);
      }
      var label:Rect = new Rect(tab.x, tab.y, tab.width - (closable ? size + style.padding : 0), tab.height);
      drawControlText(cnt.title, label, active ? Style.TEXT : Style.TITLE_TEXT, 0);
      if (closable && (active || lit)) {
        if (hover == cid || focus == cid) { drawRect(cr, Color(style.colors[Style.BUTTON_HOVER]), style.radius); }
        drawIcon(ICON_CLOSE, cr, Color(style.colors[active ? Style.TEXT : Style.TITLE_TEXT]));
      }
    }

    private function dockDrag():void {
      if (dragId == 0) { return; }
      if (focus != hashId(dragId, "!title")) {
        dragId = 0;
        return;
      }
      dockTarget();
      dropCnt.rect = new Rect();
      beginRoot(dropCnt);
      dockOverlay();
      endRoot();
    }

    private function dockRelease():void {
      if (dragId == 0 || buttons != 0) { return; }
      dockTarget();
      if (dropZone >= 0) { dockDrop(Container(containers.get(dragId))); }
      dragId = 0;
    }

    private function dockEmpty():Boolean {
      var r:DockNode = dock.root;
      return r == null || (r.leaf && r.windows.length == 0);
    }

    private function dockTarget():void {
      dropNode = null;
      dropZone = -1;
      dropEdge = false;
      dropRect = null;
      var a:Rect = dockArea;
      if (!contains(a, mouseX, mouseY)) { return; }
      var z:int = DOCK_LEFT;
      while (z <= DOCK_BOTTOM) {
        if (contains(dockGuide(a, z, true), mouseX, mouseY)) {
          dropZone = z;
          dropEdge = true;
          dropRect = dockShare(a, z, 0.25);
          return;
        }
        z += 1;
      }
      if (dockEmpty()) {
        if (contains(dockGuide(a, DOCK_CENTER, false), mouseX, mouseY)) {
          dropNode = dock.root;
          dropZone = DOCK_CENTER;
          dropRect = a;
        }
        return;
      }
      var n:DockNode = dock.leafAt(mouseX, mouseY);
      if (n == null) { return; }
      z = DOCK_CENTER;
      while (z <= DOCK_BOTTOM) {
        if (contains(dockGuide(n.rect, z, false), mouseX, mouseY)) {
          dropNode = n;
          dropZone = z;
          dropRect = z == DOCK_CENTER ? n.rect : dockShare(n.rect, z, 0.5);
          return;
        }
        z += 1;
      }
      if (mouseY < n.rect.y + style.tabHeight && n.windows.length > 0) {
        dropNode = n;
        dropZone = DOCK_CENTER;
        dropRect = n.rect;
      }
    }

    private function dockDrop(cnt:Container):void {
      var n:DockNode;
      dock.remove(cnt.id);
      if (dropEdge) { n = dock.split(dockRoot(), dropZone, 0.25); }
      else if (dockEmpty()) { n = dockRoot(); }
      else if (dropZone == DOCK_CENTER) { n = dropNode; }
      else { n = dock.split(dropNode, dropZone, 0.5); }
      dock.add(n, cnt.id);
      n.active = cnt.id;
    }

    private function dockShare(r:Rect, side:int, t:Number):Rect {
      if (side == DOCK_LEFT) { return new Rect(r.x, r.y, r.width * t, r.height); }
      if (side == DOCK_RIGHT) { return new Rect(r.x + r.width * (1 - t), r.y, r.width * t, r.height); }
      if (side == DOCK_TOP) { return new Rect(r.x, r.y, r.width, r.height * t); }
      return new Rect(r.x, r.y + r.height * (1 - t), r.width, r.height * t);
    }

    private function dockGuide(r:Rect, side:int, outer:Boolean):Rect {
      var s:Number = style.tabHeight + 4;
      var g:Number = 4;
      var cx:Number = r.x + r.width / 2 - s / 2;
      var cy:Number = r.y + r.height / 2 - s / 2;
      if (outer) {
        if (side == DOCK_LEFT) { return new Rect(r.x + 8, cy, s, s); }
        if (side == DOCK_RIGHT) { return new Rect(r.x + r.width - 8 - s, cy, s, s); }
        if (side == DOCK_TOP) { return new Rect(cx, r.y + 8, s, s); }
        return new Rect(cx, r.y + r.height - 8 - s, s, s);
      }
      if (side == DOCK_LEFT) { return new Rect(cx - s - g, cy, s, s); }
      if (side == DOCK_RIGHT) { return new Rect(cx + s + g, cy, s, s); }
      if (side == DOCK_TOP) { return new Rect(cx, cy - s - g, s, s); }
      if (side == DOCK_BOTTOM) { return new Rect(cx, cy + s + g, s, s); }
      return new Rect(cx, cy, s, s);
    }

    private function dockOverlay():void {
      var accent:Color = Color(style.colors[Style.ACCENT]);
      if (dropRect != null) {
        drawRect(dropRect, new Color(accent.r, accent.g, accent.b, 0.25), style.radius);
        drawBox(dropRect, accent);
      }
      var z:int = DOCK_LEFT;
      while (z <= DOCK_BOTTOM) {
        drawDockGuide(dockGuide(dockArea, z, true), z, dropEdge && dropZone == z);
        z += 1;
      }
      if (dockEmpty()) {
        drawDockGuide(dockGuide(dockArea, DOCK_CENTER, false), DOCK_CENTER, dropZone == DOCK_CENTER);
        return;
      }
      var n:DockNode = dock.leafAt(mouseX, mouseY);
      if (n == null) { return; }
      z = DOCK_CENTER;
      while (z <= DOCK_BOTTOM) {
        drawDockGuide(dockGuide(n.rect, z, false), z, !dropEdge && dropNode == n && dropZone == z);
        z += 1;
      }
    }

    private function drawDockGuide(r:Rect, side:int, hot:Boolean):void {
      var bg:Color = Color(style.colors[hot ? Style.BUTTON_FOCUS : Style.BUTTON]);
      var fg:Color = Color(style.colors[hot ? Style.ACCENT_HOVER : Style.TITLE_TEXT]);
      drawRect(r, new Color(bg.r, bg.g, bg.b, bg.a * 0.45));
      var m:Number = 7;
      var s:Number = r.width - m * 2;
      var mini:Rect = dockShare(new Rect(r.x + m, r.y + m, s, s), side, 0.5);
      if (side == DOCK_CENTER) { mini = new Rect(r.x + m, r.y + m, s, s); }
      drawRect(mini, new Color(fg.r, fg.g, fg.b, fg.a * 0.7));
    }

    private function pushBody(cnt:Container, body:Rect, opt:int):void {
      if ((opt & NO_SCROLL) == 0) { scrollbars(cnt, body); }
      var pad:Number = style.padding;
      pushLayout(new Rect(body.x + pad, body.y + pad, body.width - pad * 2, body.height - pad * 2), cnt.scrollX, cnt.scrollY);
      cnt.body = body;
    }

    private function popContainer():void {
      var cnt:Container = Container(containerStack[containerStack.length - 1]);
      var l:Layout = layout();
      cnt.contentWidth = l.maxX - l.body.x;
      cnt.contentHeight = l.maxY - l.body.y;
      containerStack.pop();
      layoutStack.pop();
      popId();
    }

    private function scrollbars(cnt:Container, body:Rect):void {
      var sz:Number = style.scrollbarSize;
      var csw:Number = cnt.contentWidth + style.padding * 2;
      var csh:Number = cnt.contentHeight + style.padding * 2;
      pushClip(body);
      if (csh > cnt.body.height) { body.width -= sz; }
      if (csw > cnt.body.width) { body.height -= sz; }
      var maxy:Number = csh - body.height;
      if (maxy > 0 && body.height > 0) {
        var idy:int = getId("!scrollbary");
        var basey:Rect = new Rect(body.x + body.width, body.y, sz, body.height);
        updateControl(idy, basey, 0);
        drawFrame(basey, Style.SCROLL_BASE);
        var thumby:Rect = new Rect(basey.x, basey.y, basey.width, Math.max(style.thumbSize, basey.height * body.height / csh));
        thumby.y += cnt.scrollY * (basey.height - thumby.height) / maxy;
        drawFrame(inset(thumby, 2, 0), Style.SCROLL_THUMB);
        if (mouseOver(body)) { scrollTarget = cnt; }
        if (focus == idy && buttons == LEFT) { cnt.scrollY += deltaY * csh / basey.height; }
        cnt.scrollY = Math.max(0, Math.min(maxy, cnt.scrollY));
      } else {
        cnt.scrollY = 0;
      }
      var maxx:Number = csw - body.width;
      if (maxx > 0 && body.width > 0) {
        var idx:int = getId("!scrollbarx");
        var basex:Rect = new Rect(body.x, body.y + body.height, body.width, sz);
        updateControl(idx, basex, 0);
        drawFrame(basex, Style.SCROLL_BASE);
        var thumbx:Rect = new Rect(basex.x, basex.y, Math.max(style.thumbSize, basex.width * body.width / csw), basex.height);
        thumbx.x += cnt.scrollX * (basex.width - thumbx.width) / maxx;
        drawFrame(inset(thumbx, 0, 2), Style.SCROLL_THUMB);
        if (mouseOver(body)) { scrollTarget = cnt; }
        if (focus == idx && buttons == LEFT) { cnt.scrollX += deltaX * csw / basex.width; }
        cnt.scrollX = Math.max(0, Math.min(maxx, cnt.scrollX));
      } else {
        cnt.scrollX = 0;
      }
      popClip();
    }

    private function headerAt(label:String, tree:Boolean, opt:int):Boolean {
      var id:int = getId(label);
      var active:Boolean = trees.has(id);
      var expanded:Boolean = (opt & EXPANDED) != 0 ? !active : active;
      row([-1], 0);
      var r:Rect = next();
      updateControl(id, r, 0);
      if (pressed == LEFT && focus == id) { active = !active; }
      if (active) { trees.set(id, true); }
      else if (trees.has(id)) { trees.remove(id); }
      expanded = (opt & EXPANDED) != 0 ? !active : active;
      if (tree) {
        if (focus == id || hover == id) { drawFrame(r, Style.BUTTON + (focus == id ? 2 : 1)); }
      } else {
        drawControlFrame(id, r, Style.BUTTON, 0);
      }
      drawIcon(expanded ? ICON_EXPANDED : ICON_COLLAPSED, new Rect(r.x, r.y, r.height, r.height), Color(style.colors[Style.TEXT]));
      drawControlText(label, new Rect(r.x + r.height - style.padding, r.y, r.width - r.height + style.padding, r.height), Style.TEXT, 0);
      return expanded;
    }

    private function drawFrame(r:Rect, slot:int):void {
      var rad:Number = style.radius;
      var border:Color = Color(style.colors[Style.BORDER]);
      if (slot == Style.SCROLL_BASE || slot == Style.SCROLL_THUMB) {
        drawRect(r, Color(style.colors[slot]), Math.min(rad, r.width / 2));
        return;
      }
      if (slot == Style.TITLE_BG) {
        drawRect(r, Color(style.colors[slot]), rad);
        drawRect(new Rect(r.x, r.y + r.height - rad, r.width, rad), Color(style.colors[slot]));
        return;
      }
      if (border.a > 0) { drawRect(new Rect(r.x - 1, r.y - 1, r.width + 2, r.height + 2), border, rad + 1); }
      drawRect(r, Color(style.colors[slot]), rad);
    }

    private function inset(r:Rect, dx:Number, dy:Number):Rect {
      return new Rect(r.x + dx, r.y + dy, r.width - dx * 2, r.height - dy * 2);
    }

    private function inHoverRoot():Boolean {
      var i:int = containerStack.length - 1;
      while (i >= 0) {
        var c:Container = Container(containerStack[i]);
        if (c == hoverRoot) { return true; }
        if (c.root) { break; }
        i -= 1;
      }
      return false;
    }

    private function contains(r:Rect, x:Number, y:Number):Boolean {
      return x >= r.x && x < r.x + r.width && y >= r.y && y < r.y + r.height;
    }

    private function intersect(a:Rect, b:Rect):Rect {
      var x1:Number = Math.max(a.x, b.x);
      var y1:Number = Math.max(a.y, b.y);
      var x2:Number = Math.min(a.x + a.width, b.x + b.width);
      var y2:Number = Math.min(a.y + a.height, b.y + b.height);
      return new Rect(x1, y1, Math.max(x2 - x1, 0), Math.max(y2 - y1, 0));
    }

    private function clipRect():Rect {
      return clipStack.length == 0 ? unclipped : Rect(clipStack[clipStack.length - 1]);
    }

    private function pushClip(r:Rect):void {
      clipStack.push(intersect(r, clipRect()));
    }

    private function popClip():void {
      clipStack.pop();
    }

    private function setClip(r:Rect):void {
      var cmd:Command = new Command();
      cmd.type = Command.CLIP;
      cmd.x = r.x;
      cmd.y = r.y;
      cmd.w = r.width;
      cmd.h = r.height;
      add(cmd);
    }

    // 0: outside the clip, 1: inside, 2: partly
    private function checkClip(r:Rect):int {
      var c:Rect = clipRect();
      if (r.x > c.x + c.width || r.x + r.width < c.x || r.y > c.y + c.height || r.y + r.height < c.y) { return 0; }
      if (r.x >= c.x && r.x + r.width <= c.x + c.width && r.y >= c.y && r.y + r.height <= c.y + c.height) { return 1; }
      return 2;
    }
  }
}
