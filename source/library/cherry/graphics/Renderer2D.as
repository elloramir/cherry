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

package cherry.graphics {
  import cherry.graphics.gpu.GPU;
  import cherry.graphics.gpu.Shader;
  import cherry.gui.Command;
  import cherry.gui.GUI;
  import cherry.graphics.gpu.Texture;

  /**
   * Immediate-mode 2D drawing on a GPU: pixel coordinates with the origin at the top-left corner and y growing downward.
   * Call `begin()` at the start of a frame (or after selecting a render target); what is drawn is shown when the frame ends.
   * The color, line width, blend mode, shader and transform apply to everything drawn after they are set.
   *
   * <pre>
   * gfx.begin();
   * gfx.clear(Color.hex(0x202030));
   * gfx.setColor(Color.hex(0xffcc00));
   * gfx.roundRect(20, 20, 200, 60, 12);
   * gfx.setColor(new Color(1, 1, 1));
   * gfx.print(Font.standard(), "hello", 36, 36);
   * </pre>
   */
  public class Renderer2D {
    private var device:GPU;
    private var red:Number = 1;
    private var green:Number = 1;
    private var blue:Number = 1;
    private var alpha:Number = 1;
    private var thickness:Number = 1;
    private var fonts:Array = [];
    private var atlases:Array = [];

    public function Renderer2D(gpu:GPU) {
      device = gpu;
    }

    /** The device it draws on. */
    public function get gpu():GPU { return device; }

    /** Starts 2D drawing: a pixel projection for the window (or the render target), no transform, no texture, a white color and a line width of 1. */
    public function begin():void {
      var target:Texture = device.target;
      device.matrixMode(GPU.PROJECTION);
      device.loadIdentity();
      if (target == null) { device.ortho(0, device.window.width(), device.window.height(), 0, -1, 1); }
      else { device.ortho(0, target.width, target.height, 0, -1, 1); }
      device.matrixMode(GPU.MODELVIEW);
      device.loadIdentity();
      device.setTexture(null);
      thickness = 1;
      color(1, 1, 1, 1);
    }

    /** Clears the frame with a color. */
    public function clear(c:Color):void {
      device.clear(c.r, c.g, c.b, c.a);
    }

    // state

    /** Sets the color of what is drawn next (it also tints textures and text). */
    public function setColor(c:Color):void {
      color(c.r, c.g, c.b, c.a);
    }

    /** Sets the color from components between 0 and 1. */
    public function color(r:Number, g:Number, b:Number, a:Number = 1):void {
      red = r;
      green = g;
      blue = b;
      alpha = a;
      device.color4f(r, g, b, a);
    }

    /** Sets the color from 0xRRGGBB and an opacity between 0 and 1. */
    public function colorHex(rgb:int, a:Number = 1):void {
      color(((rgb >> 16) & 255) / 255, ((rgb >> 8) & 255) / 255, (rgb & 255) / 255, a);
    }

    /** The current color. */
    public function getColor():Color {
      return new Color(red, green, blue, alpha);
    }

    /** Thickness in pixels of lines and outlines. */
    public function get lineWidth():Number { return thickness; }
    public function set lineWidth(v:Number):void { thickness = v; }

    /** Selects how what is drawn next is mixed into the frame (`GPU.BLEND_*`). */
    public function setBlend(mode:int):void { device.setBlend(mode); }

    /** Runs what is drawn next through a shader; null goes back to the default one. */
    public function setShader(shader:Shader):void { device.setShader(shader); }

    /** Restricts drawing to a rectangle of the window or target, in pixels (the transform does not apply). */
    public function scissor(x:int, y:int, w:int, h:int):void { device.scissor(x, y, w, h); }

    /** Lifts the restriction of `scissor`. */
    public function noScissor():void {
      var target:Texture = device.target;
      if (target == null) { device.scissor(0, 0, device.window.width(), device.window.height()); }
      else { device.scissor(0, 0, target.width, target.height); }
    }

    // transform

    /** Saves the transform. */
    public function push():void { device.pushMatrix(); }
    /** Restores the saved transform. */
    public function pop():void { device.popMatrix(); }
    /** Removes the transform. */
    public function resetTransform():void {
      device.matrixMode(GPU.MODELVIEW);
      device.loadIdentity();
    }
    /** Moves what is drawn next. */
    public function translate(x:Number, y:Number):void { device.translatef(x, y, 0); }
    /** Rotates what is drawn next by `angle` radians around the origin. */
    public function rotate(angle:Number):void { device.rotatef(angle * 57.29577951308232, 0, 0, 1); }
    /** Scales what is drawn next. */
    public function scale(x:Number, y:Number):void { device.scalef(x, y, 1); }

    // filled shapes

    /** Filled rectangle. */
    public function rect(x:Number, y:Number, w:Number, h:Number):void {
      device.begin(GPU.QUADS);
      device.vertex2f(x, y);
      device.vertex2f(x + w, y);
      device.vertex2f(x + w, y + h);
      device.vertex2f(x, y + h);
      device.end();
    }

    /** Filled rectangle with the corners colored (top-left, top-right, bottom-right, bottom-left); the current color is kept. */
    public function gradientRect(x:Number, y:Number, w:Number, h:Number, topLeft:Color, topRight:Color, bottomRight:Color, bottomLeft:Color):void {
      device.begin(GPU.QUADS);
      device.color4f(topLeft.r, topLeft.g, topLeft.b, topLeft.a);
      device.vertex2f(x, y);
      device.color4f(topRight.r, topRight.g, topRight.b, topRight.a);
      device.vertex2f(x + w, y);
      device.color4f(bottomRight.r, bottomRight.g, bottomRight.b, bottomRight.a);
      device.vertex2f(x + w, y + h);
      device.color4f(bottomLeft.r, bottomLeft.g, bottomLeft.b, bottomLeft.a);
      device.vertex2f(x, y + h);
      device.end();
      device.color4f(red, green, blue, alpha);
    }

    /** Filled rectangle with rounded corners of radius `radius`. */
    public function roundRect(x:Number, y:Number, w:Number, h:Number, radius:Number, segments:int = 0):void {
      fan(x + w / 2, y + h / 2, roundRectPoints(x, y, w, h, radius, segments));
    }

    /** Filled triangle. */
    public function triangle(x1:Number, y1:Number, x2:Number, y2:Number, x3:Number, y3:Number):void {
      device.begin(GPU.TRIANGLES);
      device.vertex2f(x1, y1);
      device.vertex2f(x2, y2);
      device.vertex2f(x3, y3);
      device.end();
    }

    /** Filled circle; `segments` 0 picks a number that looks round for the radius. */
    public function circle(cx:Number, cy:Number, radius:Number, segments:int = 0):void {
      ellipse(cx, cy, radius, radius, segments);
    }

    /** Filled ellipse. */
    public function ellipse(cx:Number, cy:Number, rx:Number, ry:Number, segments:int = 0):void {
      var n:int = segments > 0 ? segments : segmentsFor(Math.max(rx, ry));
      var pts:Array = [];
      arc(cx, cy, rx, ry, 0, Math.PI * 2, n, pts, false);
      fan(cx, cy, pts);
    }

    /** Filled pie slice from angle `from` to `to` (radians, clockwise from the right). */
    public function pie(cx:Number, cy:Number, radius:Number, from:Number, to:Number, segments:int = 0):void {
      var n:int = segments > 0 ? segments : Math.max(2, int(segmentsFor(radius) * Math.abs(to - from) / (Math.PI * 2)));
      var pts:Array = [];
      arc(cx, cy, radius, radius, from, to, n, pts, true);
      device.begin(GPU.TRIANGLES);
      var i:int = 0;
      while (i + 3 < pts.length) {
        device.vertex2f(cx, cy);
        device.vertex2f(pts[i], pts[i + 1]);
        device.vertex2f(pts[i + 2], pts[i + 3]);
        i += 2;
      }
      device.end();
    }

    /** Filled convex polygon from a flat list of coordinates: [x0, y0, x1, y1, ...]. */
    public function polygon(points:Array):void {
      var n:int = points.length / 2;
      if (n < 3) { return; }
      var cx:Number = 0;
      var cy:Number = 0;
      var i:int = 0;
      while (i < n) {
        cx += points[i * 2];
        cy += points[i * 2 + 1];
        i += 1;
      }
      fan(cx / n, cy / n, points);
    }

    // lines and outlines

    /** A point of the current line width. */
    public function point(x:Number, y:Number):void {
      var h:Number = Math.max(thickness, 1) / 2;
      rect(x - h, y - h, h * 2, h * 2);
    }

    /** Line segment. */
    public function line(x1:Number, y1:Number, x2:Number, y2:Number):void {
      if (thickness <= 1) {
        device.begin(GPU.LINES);
        device.vertex2f(x1, y1);
        device.vertex2f(x2, y2);
        device.end();
      } else {
        path([x1, y1, x2, y2], false);
      }
    }

    /** Connected segments through a flat list of coordinates; `closed` also joins the last point to the first. */
    public function polyline(points:Array, closed:Boolean = false):void {
      path(points, closed);
    }

    /** Outline of a polygon. */
    public function polygonLines(points:Array):void {
      path(points, true);
    }

    /** Rectangle outline. */
    public function rectLines(x:Number, y:Number, w:Number, h:Number):void {
      if (thickness <= 1) {
        path([x, y, x + w, y, x + w, y + h, x, y + h], true);
        return;
      }
      var t:Number = thickness / 2;
      device.begin(GPU.QUADS);
      quadAt(x - t, y - t, w + thickness, thickness);
      quadAt(x - t, y + h - t, w + thickness, thickness);
      quadAt(x - t, y + t, thickness, h - thickness);
      quadAt(x + w - t, y + t, thickness, h - thickness);
      device.end();
    }

    /** Outline of a rectangle with rounded corners. */
    public function roundRectLines(x:Number, y:Number, w:Number, h:Number, radius:Number, segments:int = 0):void {
      path(roundRectPoints(x, y, w, h, radius, segments), true);
    }

    /** Triangle outline. */
    public function triangleLines(x1:Number, y1:Number, x2:Number, y2:Number, x3:Number, y3:Number):void {
      path([x1, y1, x2, y2, x3, y3], true);
    }

    /** Circle outline. */
    public function circleLines(cx:Number, cy:Number, radius:Number, segments:int = 0):void {
      ellipseLines(cx, cy, radius, radius, segments);
    }

    /** Ellipse outline. */
    public function ellipseLines(cx:Number, cy:Number, rx:Number, ry:Number, segments:int = 0):void {
      var n:int = segments > 0 ? segments : segmentsFor(Math.max(rx, ry));
      var pts:Array = [];
      arc(cx, cy, rx, ry, 0, Math.PI * 2, n, pts, false);
      path(pts, true);
    }

    /** Arc outline from angle `from` to `to` (radians, clockwise from the right). */
    public function arcLines(cx:Number, cy:Number, radius:Number, from:Number, to:Number, segments:int = 0):void {
      var n:int = segments > 0 ? segments : Math.max(2, int(segmentsFor(radius) * Math.abs(to - from) / (Math.PI * 2)));
      var pts:Array = [];
      arc(cx, cy, radius, radius, from, to, n, pts, true);
      path(pts, false);
    }

    // textures

    /** Draws `tex` with its top-left corner at (x, y), scaled by `scale`. */
    public function texture(tex:Texture, x:Number, y:Number, scale:Number = 1):void {
      textureRect(tex, 0, 0, tex.width, tex.height, x, y, tex.width * scale, tex.height * scale);
    }

    /** Draws the part (sx, sy, sw, sh) of `tex` at (x, y), scaled by `scale`. */
    public function textureRegion(tex:Texture, sx:Number, sy:Number, sw:Number, sh:Number, x:Number, y:Number, scale:Number = 1):void {
      textureRect(tex, sx, sy, sw, sh, x, y, sw * scale, sh * scale);
    }

    /** Stretches the part (sx, sy, sw, sh) of `tex` over the rectangle (dx, dy, dw, dh); a negative size mirrors it. */
    public function textureRect(tex:Texture, sx:Number, sy:Number, sw:Number, sh:Number, dx:Number, dy:Number, dw:Number, dh:Number):void {
      device.setTexture(tex);
      device.begin(GPU.QUADS);
      texQuad(tex, sx, sy, sw, sh, dx, dy, dw, dh);
      device.end();
      device.setTexture(null);
    }

    /** Draws `tex` at (x, y) turned by `rotation` radians and scaled around the point (ox, oy) of the texture. */
    public function textureEx(tex:Texture, x:Number, y:Number, rotation:Number = 0, sx:Number = 1, sy:Number = 1, ox:Number = 0, oy:Number = 0):void {
      push();
      translate(x, y);
      rotate(rotation);
      scale(sx, sy);
      textureRect(tex, 0, 0, tex.width, tex.height, -ox, -oy, tex.width, tex.height);
      pop();
    }

    /**
     * Draws a stretchable frame: the part (sx, sy, sw, sh) of `tex` is cut in nine by the borders (left, top, right, bottom)
     * and fills (dx, dy, dw, dh), the corners keeping their size.
     */
    public function nineSlice(tex:Texture, sx:Number, sy:Number, sw:Number, sh:Number, left:Number, top:Number, right:Number, bottom:Number,
        dx:Number, dy:Number, dw:Number, dh:Number):void {
      var sxs:Array = [sx, sx + left, sx + sw - right];
      var sws:Array = [left, sw - left - right, right];
      var sys:Array = [sy, sy + top, sy + sh - bottom];
      var shs:Array = [top, sh - top - bottom, bottom];
      var dxs:Array = [dx, dx + left, dx + dw - right];
      var dws:Array = [left, dw - left - right, right];
      var dys:Array = [dy, dy + top, dy + dh - bottom];
      var dhs:Array = [top, dh - top - bottom, bottom];
      device.setTexture(tex);
      device.begin(GPU.QUADS);
      var j:int = 0;
      while (j < 3) {
        var i:int = 0;
        while (i < 3) {
          if (sws[i] > 0 && shs[j] > 0 && dws[i] > 0 && dhs[j] > 0) {
            texQuad(tex, sxs[i], sys[j], sws[i], shs[j], dxs[i], dys[j], dws[i], dhs[j]);
          }
          i += 1;
        }
        j += 1;
      }
      device.end();
      device.setTexture(null);
    }

    // text

    /** Draws `text` with the top-left corner at (x, y); "\n" starts a new line. */
    public function print(font:Font, text:String, x:Number, y:Number, scale:Number = 1):void {
      var lines:Array = text.split("\n");
      var i:int = 0;
      while (i < lines.length) {
        run(font, String(lines[i]), x, y + i * font.lineHeight * scale, scale);
        i += 1;
      }
    }

    /** Draws a laid out `Text` with the top-left corner at (x, y), with its shadow and outline when it has them. */
    public function text(t:Text, x:Number, y:Number):void {
      var r:Number = red;
      var g:Number = green;
      var b:Number = blue;
      var a:Number = alpha;
      if (t.shadow != null) {
        setColor(t.shadow);
        textPass(t, x + t.shadowX, y + t.shadowY);
      }
      if (t.outline != null) {
        setColor(t.outline);
        var o:Number = t.outlineSize;
        textPass(t, x - o, y - o);
        textPass(t, x, y - o);
        textPass(t, x + o, y - o);
        textPass(t, x - o, y);
        textPass(t, x + o, y);
        textPass(t, x - o, y + o);
        textPass(t, x, y + o);
        textPass(t, x + o, y + o);
      }
      color(r, g, b, a);
      textPass(t, x, y);
    }

    /** Draws the windows of a finished `GUI` frame (its `commands`). The color, line width and clip are restored afterwards. */
    public function gui(g:GUI):void {
      var r:Number = red;
      var gr:Number = green;
      var b:Number = blue;
      var a:Number = alpha;
      var w:Number = thickness;
      var list:Array = g.commands;
      var i:int = 0;
      while (i < list.length) {
        var c:Command = Command(list[i]);
        if (c.type == Command.CLIP) {
          if (c.w > 1000000) { noScissor(); }
          else { scissor(int(c.x), int(c.y), int(c.w), int(c.h)); }
        } else if (c.type == Command.RECT) {
          setColor(c.color);
          if (c.radius > 0) { roundRect(c.x, c.y, c.w, c.h, Math.min(c.radius, Math.min(c.w, c.h) / 2), 6); }
          else { rect(c.x, c.y, c.w, c.h); }
        } else if (c.type == Command.TEXT) {
          setColor(c.color);
          print(c.font, c.text, c.x, c.y, c.scale);
        } else if (c.type == Command.ICON) {
          setColor(c.color);
          icon(c);
        }
        i += 1;
      }
      noScissor();
      color(r, gr, b, a);
      thickness = w;
    }

    /** Frees the texture this renderer made for a font (it is made again if the font is drawn again). */
    public function unload(font:Font):void {
      var i:int = fonts.indexOf(font);
      if (i < 0) { return; }
      Texture(atlases[i]).dispose();
      fonts.splice(i, 1);
      atlases.splice(i, 1);
    }

    // internals

    private function icon(c:Command):void {
      var m:Number = Math.min(c.w, c.h) * 0.3;
      var x:Number = c.x + (c.w - Math.min(c.w, c.h)) / 2;
      var y:Number = c.y + (c.h - Math.min(c.w, c.h)) / 2;
      var s:Number = Math.min(c.w, c.h);
      thickness = Math.max(1, s / 10);
      if (c.icon == GUI.ICON_CLOSE) {
        line(x + m, y + m, x + s - m, y + s - m);
        line(x + s - m, y + m, x + m, y + s - m);
      } else if (c.icon == GUI.ICON_CHECK) {
        polyline([x + m, y + s * 0.55, x + s * 0.45, y + s - m, x + s - m, y + m], false);
      } else if (c.icon == GUI.ICON_COLLAPSED) {
        triangle(x + s * 0.38, y + s * 0.28, x + s * 0.38, y + s * 0.72, x + s * 0.7, y + s * 0.5);
      } else if (c.icon == GUI.ICON_EXPANDED) {
        triangle(x + s * 0.28, y + s * 0.38, x + s * 0.72, y + s * 0.38, x + s * 0.5, y + s * 0.7);
      }
    }

    private function atlas(font:Font):Texture {
      var i:int = fonts.indexOf(font);
      if (i >= 0) { return Texture(atlases[i]); }
      var tex:Texture = new Texture(device, font.image.data.pointer, font.image.width, font.image.height, true);
      fonts.push(font);
      atlases.push(tex);
      return tex;
    }

    private function textPass(t:Text, x:Number, y:Number):void {
      var i:int = 0;
      var n:int = t.lineCount;
      while (i < n) {
        run(t.font, t.line(i), x + t.lineOffset(i), y + i * t.font.lineHeight * t.scale, t.scale);
        i += 1;
      }
    }

    private function run(font:Font, line:String, x:Number, y:Number, scale:Number):void {
      if (line.length == 0) { return; }
      var tex:Texture = atlas(font);
      var iw:Number = font.image.width;
      var ih:Number = font.image.height;
      if (scale == 1) {
        x = Math.round(x);
        y = Math.round(y);
      }
      device.setTexture(tex);
      device.begin(GPU.QUADS);
      var pen:Number = 0;
      var prev:int = 0;
      var i:int = 0;
      while (i < line.length) {
        var code:int = Font.codeAt(line, i);
        var g:Glyph = font.glyph(code);
        if (g != null) {
          if (prev != 0) { pen += font.kerning(prev, code); }
          if (g.width > 0 && g.height > 0) {
            var x0:Number = x + (pen + g.xoffset) * scale;
            var y0:Number = y + g.yoffset * scale;
            var x1:Number = x0 + g.width * scale;
            var y1:Number = y0 + g.height * scale;
            var u0:Number = g.x / iw;
            var v0:Number = g.y / ih;
            var u1:Number = (g.x + g.width) / iw;
            var v1:Number = (g.y + g.height) / ih;
            device.texCoord2f(u0, v0); device.vertex2f(x0, y0);
            device.texCoord2f(u1, v0); device.vertex2f(x1, y0);
            device.texCoord2f(u1, v1); device.vertex2f(x1, y1);
            device.texCoord2f(u0, v1); device.vertex2f(x0, y1);
          }
          pen += g.xadvance;
        }
        prev = code;
        i += Font.sizeAt(line, i);
      }
      device.end();
      device.setTexture(null);
    }

    private function texQuad(tex:Texture, sx:Number, sy:Number, sw:Number, sh:Number, dx:Number, dy:Number, dw:Number, dh:Number):void {
      var u0:Number = sx / tex.width;
      var v0:Number = sy / tex.height;
      var u1:Number = (sx + sw) / tex.width;
      var v1:Number = (sy + sh) / tex.height;
      if (tex.flipped) {
        v0 = 1 - v0;
        v1 = 1 - v1;
      }
      device.texCoord2f(u0, v0); device.vertex2f(dx, dy);
      device.texCoord2f(u1, v0); device.vertex2f(dx + dw, dy);
      device.texCoord2f(u1, v1); device.vertex2f(dx + dw, dy + dh);
      device.texCoord2f(u0, v1); device.vertex2f(dx, dy + dh);
    }

    private function quadAt(x:Number, y:Number, w:Number, h:Number):void {
      device.vertex2f(x, y);
      device.vertex2f(x + w, y);
      device.vertex2f(x + w, y + h);
      device.vertex2f(x, y + h);
    }

    private function segmentsFor(radius:Number):int {
      return int(Math.max(12, Math.min(96, Math.ceil(Math.sqrt(radius) * 4))));
    }

    private function fan(cx:Number, cy:Number, pts:Array):void {
      var n:int = pts.length / 2;
      device.begin(GPU.TRIANGLES);
      var i:int = 0;
      while (i < n) {
        var j:int = (i + 1) % n;
        device.vertex2f(cx, cy);
        device.vertex2f(pts[i * 2], pts[i * 2 + 1]);
        device.vertex2f(pts[j * 2], pts[j * 2 + 1]);
        i += 1;
      }
      device.end();
    }

    // appends the points of an arc; a full turn leaves out the last one (it is the first)
    private function arc(cx:Number, cy:Number, rx:Number, ry:Number, from:Number, to:Number, segments:int, out:Array, closedEnd:Boolean):void {
      var count:int = closedEnd ? segments : segments - 1;
      var i:int = 0;
      while (i <= count) {
        var a:Number = from + (to - from) * i / segments;
        out.push(cx + Math.cos(a) * rx);
        out.push(cy + Math.sin(a) * ry);
        i += 1;
      }
    }

    private function roundRectPoints(x:Number, y:Number, w:Number, h:Number, radius:Number, segments:int):Array {
      var r:Number = Math.max(0, Math.min(radius, Math.min(w, h) / 2));
      var pts:Array = [];
      if (r <= 0) { return [x, y, x + w, y, x + w, y + h, x, y + h]; }
      var n:int = segments > 0 ? segments : Math.max(4, int(segmentsFor(r) / 4));
      arc(x + r, y + r, r, r, Math.PI, Math.PI * 1.5, n, pts, true);
      arc(x + w - r, y + r, r, r, Math.PI * 1.5, Math.PI * 2, n, pts, true);
      arc(x + w - r, y + h - r, r, r, 0, Math.PI * 0.5, n, pts, true);
      arc(x + r, y + h - r, r, r, Math.PI * 0.5, Math.PI, n, pts, true);
      return pts;
    }

    // a stroke along the points, `thickness` wide, with bevelled joins
    private function path(pts:Array, closed:Boolean):void {
      var n:int = pts.length / 2;
      if (n < 2) { return; }
      var segs:int = closed ? n : n - 1;
      var i:int;
      var j:int;
      if (thickness <= 1) {
        device.begin(GPU.LINES);
        i = 0;
        while (i < segs) {
          j = (i + 1) % n;
          device.vertex2f(pts[i * 2], pts[i * 2 + 1]);
          device.vertex2f(pts[j * 2], pts[j * 2 + 1]);
          i += 1;
        }
        device.end();
        return;
      }
      var h:Number = thickness / 2;
      device.begin(GPU.QUADS);
      i = 0;
      while (i < segs) {
        j = (i + 1) % n;
        var x1:Number = pts[i * 2];
        var y1:Number = pts[i * 2 + 1];
        var x2:Number = pts[j * 2];
        var y2:Number = pts[j * 2 + 1];
        var dx:Number = x2 - x1;
        var dy:Number = y2 - y1;
        var len:Number = Math.sqrt(dx * dx + dy * dy);
        if (len > 0) {
          var nx:Number = -dy / len * h;
          var ny:Number = dx / len * h;
          device.vertex2f(x1 + nx, y1 + ny);
          device.vertex2f(x2 + nx, y2 + ny);
          device.vertex2f(x2 - nx, y2 - ny);
          device.vertex2f(x1 - nx, y1 - ny);
        }
        i += 1;
      }
      device.end();
      device.begin(GPU.TRIANGLES);
      i = closed ? 0 : 1;
      var last:int = closed ? n : n - 1;
      while (i < last) {
        var p:int = (i + n - 1) % n;
        var q:int = (i + 1) % n;
        var vx:Number = pts[i * 2];
        var vy:Number = pts[i * 2 + 1];
        var ax:Number = vx - pts[p * 2];
        var ay:Number = vy - pts[p * 2 + 1];
        var bx:Number = pts[q * 2] - vx;
        var by:Number = pts[q * 2 + 1] - vy;
        var al:Number = Math.sqrt(ax * ax + ay * ay);
        var bl:Number = Math.sqrt(bx * bx + by * by);
        if (al > 0 && bl > 0) {
          var n1x:Number = -ay / al * h;
          var n1y:Number = ax / al * h;
          var n2x:Number = -by / bl * h;
          var n2y:Number = bx / bl * h;
          device.vertex2f(vx, vy);
          device.vertex2f(vx + n1x, vy + n1y);
          device.vertex2f(vx + n2x, vy + n2y);
          device.vertex2f(vx, vy);
          device.vertex2f(vx - n1x, vy - n1y);
          device.vertex2f(vx - n2x, vy - n2y);
        }
        i += 1;
      }
      device.end();
    }
  }
}
