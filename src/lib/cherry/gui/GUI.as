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

package cherry.gui {
  import cherry.collections.Dictionary;
  import cherry.geom.Rect;
  import cherry.graphics.Color;
  import cherry.graphics.Font;
  import cherry.system.Keyboard;
  import cherry.system.Mouse;

  /**
   * An immediate-mode user interface: every frame the program describes the windows and controls it wants and gets their results back,
   * and the GUI keeps only what it must between frames (which window is on top, where it is, what is scrolled, what has focus).
   * It draws nothing: a frame produces a list of `Command` that `Renderer2D.gui` carries out.
   *
   * <pre>
   * gui.poll();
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
   * The controls must be inside a window (or a panel inside one). Feed the input with `poll()`, or with the `mouse*`, `key*` and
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

    public function GUI(font:Font) {
      style = new Style(font);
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

    /** Reads the mouse and the keyboard of the program (`cherry.system`); call it once per frame, before `begin`. */
    public function poll():void {
      var x:Number = Mouse.x();
      var y:Number = Mouse.y();
      var b:int = 0;
      var i:int = 0;
      while (i < 3) {
        var mask:int = 1 << i;
        var held:Boolean = Mouse.isButtonDown(i);
        if (held && (buttons & mask) == 0) { mouseDown(x, y, mask); }
        else if (!held && (buttons & mask) != 0) { mouseUp(x, y, mask); }
        i += 1;
      }
      mouseMove(x, y);
      pollKey(Keyboard.SHIFT, KEY_SHIFT);
      pollKey(Keyboard.CONTROL, KEY_CTRL);
      pollKey(Keyboard.ALT, KEY_ALT);
      pollKey(Keyboard.BACKSPACE, KEY_BACKSPACE);
      pollKey(Keyboard.ENTER, KEY_RETURN);
      var shift:Boolean = Keyboard.isKeyDown(Keyboard.SHIFT);
      var code:int = 32;
      while (code < 127) {
        var now:Boolean = Keyboard.isKeyDown(code);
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
      hoverRoot = nextHoverRoot;
      nextHoverRoot = null;
      deltaX = mouseX - lastMouseX;
      deltaY = mouseY - lastMouseY;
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
      if (pressed != 0 && nextHoverRoot != null && nextHoverRoot.zindex < lastZ && nextHoverRoot.zindex >= 0) {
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
      var h:int = idStack.length > 0 ? int(idStack[idStack.length - 1]) : 2166136;
      var i:int = 0;
      while (i < name.length) {
        h = (h * 31 + name.charCodeAt(i)) & 2147483647;
        i += 1;
      }
      lastId = h;
      return h;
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

    /** A filled rectangle. */
    public function drawRect(r:Rect, color:Color):void {
      var c:Rect = intersect(r, clipRect());
      if (c.width > 0 && c.height > 0) {
        var cmd:Command = new Command();
        cmd.type = Command.RECT;
        cmd.x = c.x;
        cmd.y = c.y;
        cmd.w = c.width;
        cmd.h = c.height;
        cmd.color = color;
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
      if (state) { drawIcon(ICON_CHECK, box, Color(style.colors[Style.TEXT])); }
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
      drawControlFrame(id, new Rect(base.x + x, base.y, w, base.height), Style.BUTTON, opt);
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
      idStack.push(id);
      if (cnt.rect.width == 0) { cnt.rect = new Rect(x, y, w, h); }
      beginRoot(cnt);
      var rect:Rect = cnt.rect;
      var body:Rect = new Rect(rect.x, rect.y, rect.width, rect.height);
      if ((opt & NO_FRAME) == 0) { drawFrame(rect, Style.WINDOW_BG); }
      if ((opt & NO_TITLE) == 0) {
        var tr:Rect = new Rect(rect.x, rect.y, rect.width, style.titleHeight);
        drawFrame(tr, Style.TITLE_BG);
        var titleId:int = getId("!title");
        updateControl(titleId, tr, opt);
        drawControlText(title, tr, Style.TITLE_TEXT, opt);
        if (titleId == focus && buttons == LEFT) {
          cnt.rect.x += deltaX;
          cnt.rect.y += deltaY;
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

    // internals

    private function pollKey(code:int, flag:int):void {
      var now:Boolean = Keyboard.isKeyDown(code);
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
        drawFrame(thumby, Style.SCROLL_THUMB);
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
        drawFrame(thumbx, Style.SCROLL_THUMB);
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
      drawRect(r, Color(style.colors[slot]));
      if (slot == Style.SCROLL_BASE || slot == Style.SCROLL_THUMB || slot == Style.TITLE_BG) { return; }
      var border:Color = Color(style.colors[Style.BORDER]);
      if (border.a > 0) { drawBox(new Rect(r.x - 1, r.y - 1, r.width + 2, r.height + 2), border); }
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
