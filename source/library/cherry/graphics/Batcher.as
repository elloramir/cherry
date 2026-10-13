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
  import cherry.graphics.font.Font;
  import cherry.graphics.font.Glyph;
  import cherry.graphics.font.Text;
  import cherry.math.Matrix;
  import cherry.math.Matrix4;
  import cherry.math.Rect;
  import cherry.gui.Command;
  import cherry.gui.GUI;
  import cherry.system.Window;

  /** One run of the vertices of a `Batcher` drawn with the same state (internal to it). */
  internal class BatcherBatch {
    public var shader:Shader;
    public var blend:int;
    public var texture:Texture;
    public var clip:Rect;
    public var primitive:int;
    public var first:int;
    public var count:int;
  }

  /**
   * Records what is drawn in a frame, and draws it all at once: 2D drawing in pixel coordinates, the origin at the top-left corner
   * and y growing downward. Nothing is sent to the graphics device while recording, so the order of the calls is the order of
   * drawing, and the state (blend mode, scissor, shader, mode, transform) only cuts the vertices into batches of the same state.
   * A change of texture cuts them too, except for what needs none (shapes), which joins whichever batch is open.
   *
   * `beginFrame()` forgets what was recorded, and `endFrame()` (or `render`, which takes a viewport, a scissor and a projection) draws it into
   * the active frame buffer, as often as wanted.
   *
   * <pre>
   * batcher.beginFrame();
   * batcher.setColor(Color.hex(0xffcc00));
   * batcher.roundRect(20, 20, 200, 60, 12);
   * batcher.setColor(new Color(1, 1, 1));
   * batcher.print("hello", 36, 36);
   * batcher.clear(Color.hex(0x202030));
   * batcher.endFrame();
   * </pre>
   *
   * Every vertex says how its texture is used (a `Mode`): `NORMAL` multiplies it with the color, `WASH` takes only its alpha
   * and `FILL` ignores it, which is what the shapes do. Textures and shaders are the ones of `Texture` and `Shader`: one destroyed
   * while the batcher holds what refers to it makes `render` fail, so `clear()` first.
   */
  public class Batcher {
    /** Mode: the texture multiplied by the color (images and text). */
    public static const NORMAL:int = 0;
    /** Mode: the color, with the alpha of the texture. */
    public static const WASH:int = 1;
    /** Mode: the color alone. */
    public static const FILL:int = 2;

    /** Blend mode : the source replaces the destination. */
    public static const BLEND_NONE:int = 0;
    /** Blend mode: the source is mixed in by its alpha (the default). */
    public static const BLEND_ALPHA:int = 1;
    /** Blend mode: like `BLEND_ALPHA` for a source whose color is already multiplied by its alpha. */
    public static const BLEND_PREMULTIPLIED:int = 2;
    /** Blend mode: the source, scaled by its alpha, is added to the destination. */
    public static const BLEND_ADD:int = 3;
    /** Blend mode: the source, scaled by its alpha, is taken from the destination. */
    public static const BLEND_SUBTRACT:int = 4;
    /** Blend mode: the source is multiplied with the destination. */
    public static const BLEND_MULTIPLY:int = 5;
    /** Blend mode: the inverse of the product of the inverses, which only lightens. */
    public static const BLEND_SCREEN:int = 6;

    /** Bytes of a vertex: position in 2D, a texture coordinate, a color and the modes. */
    public static const VERTEX_SIZE:int = 24;

    private static const BITS:Vector.<int> = new <int>[255, 255 << 8, 255 << 16];

    /**
     * The vertex stage of the batcher's shader, for the shaders a program makes to draw with it. It reads the vertex of 24 bytes
     * (`position`, `texcoord`, `color` and `modes`, at the locations 0 to 3), has the uniform `mat4 mvp`, and gives the fragment stage
     * `uv`, `tint` (the color of the vertex) and `mode` (what `NORMAL`, `WASH` and `FILL` set, in x, y and z).
     */
    public static const VERTEX_SHADER:String =
      "#version 300 es\n" +
      "uniform mat4 mvp;\n" +
      "layout(location = 0) in vec2 position;\n" +
      "layout(location = 1) in vec2 texcoord;\n" +
      "layout(location = 2) in vec4 color;\n" +
      "layout(location = 3) in vec4 modes;\n" +
      "out vec2 uv;\n" +
      "out vec4 tint;\n" +
      "out vec4 mode;\n" +
      "void main() {\n" +
      "  gl_Position = mvp * vec4(position, 0.0, 1.0);\n" +
      "  uv = texcoord;\n" +
      "  tint = color;\n" +
      "  mode = modes;\n" +
      "}\n";

    /** The fragment stage of the batcher's shader: the texture times the color, the color with the alpha of the texture, or the color alone, as `mode` says. It is the model for the ones a program writes. */
    public static const FRAGMENT_SHADER:String =
      "#version 300 es\n" +
      "precision highp float;\n" +
      "uniform sampler2D tex;\n" +
      "in vec2 uv;\n" +
      "in vec4 tint;\n" +
      "in vec4 mode;\n" +
      "out vec4 frag_color;\n" +
      "void main() {\n" +
      "  vec4 t = texture(tex, uv);\n" +
      "  frag_color = mode.x * t * tint + mode.y * vec4(tint.rgb, tint.a * t.a) + mode.z * tint;\n" +
      "}\n";

    private static var standard:Shader;
    private static var white:Texture;

    private var vao:int;
    private var vbo:int;
    private var ibo:int;
    private var uploads:int;
    private var draws:int;
    private var verts:int;
    private var vertsCapacity:int;
    private var vertexTotal:int;
    private var indices:int;
    private var indicesCapacity:int;
    private var indexTotal:int;
    private var batches:Array = [];
    private var open:BatcherBatch;
    private var base:int;
    private var bits:int;
    private var dirty:Boolean = true;

    /** The transform of what is drawn next. */
    public var matrix:Matrix = new Matrix();
    private var saved:Vector.<Matrix> = new Vector.<Matrix>();
    private var pushed:int;
    private var blend:int = BLEND_ALPHA;
    private var blends:Vector.<int> = new Vector.<int>();
    private var clip:Rect;
    private var clips:Vector.<Rect> = new Vector.<Rect>();
    private var shader:Shader;
    private var shaders:Vector.<Shader> = new Vector.<Shader>();
    private var mode:int = NORMAL;
    private var modes:Vector.<int> = new Vector.<int>();

    private var red:Number = 1;
    private var green:Number = 1;
    private var blue:Number = 1;
    private var alpha:Number = 1;
    private var packed:int = -1;
    private var thickness:Number = 1;
    private var textFont:Font;
    private var fonts:Array = [];
    private var atlases:Array = [];
    private var target:FrameBuffer;

    /** Recording needs nothing but memory; the window is only needed to draw textures and text, and to `render`. */
    public function Batcher() {}

    /** The frame buffer this batcher clears and draws into, or null for the window. Setting it makes it the active one at once, and needs the window. */
    public function get frameBuffer():FrameBuffer { return target; }
    public function set frameBuffer(fb:FrameBuffer):void {
      target = fb;
      select();
    }

    /** Clears the frame buffer, and its depth, with a color, discarding what was drawn before. The scissor does not apply. */
    public function clear(c:Color):void {
      select();
      OpenGL.depthMask(1);
      OpenGL.clearColor(c.r, c.g, c.b, c.a);
      OpenGL.clearDepthf(1);
      OpenGL.clear(OpenGL.COLOR_BUFFER_BIT | OpenGL.DEPTH_BUFFER_BIT);
    }

    /** Draw calls the last `render` made. */
    public function get drawCalls():int { return draws; }
    /** Bytes of vertices and indices the last `render` uploaded. */
    public function get uploadedBytes():int { return uploads; }
    /** Vertices recorded. */
    public function get vertexCount():int { return vertexTotal; }
    /** Indices recorded, three for each triangle. */
    public function get indexCount():int { return indexTotal; }
    /** Batches recorded: the draws `render` makes. */
    public function get batchCount():int { return batches.length; }

    /** Starts a frame: forgets everything recorded, and puts back the state: no transform, alpha blending, no scissor, the standard shader, the normal mode, a white color and a line width of 1. */
    public function beginFrame():void {
      vertexTotal = 0;
      indexTotal = 0;
      batches.length = 0;
      open = null;
      dirty = true;
      matrix.identity();
      pushed = 0;
      blend = BLEND_ALPHA;
      blends.length = 0;
      clip = null;
      clips.length = 0;
      shader = null;
      shaders.length = 0;
      mode = NORMAL;
      modes.length = 0;
      thickness = 1;
      color(1, 1, 1, 1);
    }

    /** Frees the memory the batcher holds, and the textures it made for fonts. */
    public function dispose():void {
      while (fonts.length > 0) { unload(Font(fonts[0])); }
      memFree(verts);
      memFree(indices);
      if (vao != 0) {
        OpenGL.deleteVertexArray(vao);
        OpenGL.deleteBuffer(vbo);
        OpenGL.deleteBuffer(ibo);
        vao = 0;
        vbo = 0;
        ibo = 0;
      }
      verts = 0;
      indices = 0;
      vertsCapacity = 0;
      indicesCapacity = 0;
      beginFrame();
    }

    /** Ends a frame: draws what was recorded into the frame buffer, all of it. See `render`. */
    public function endFrame():void { render(); }

    /**
     * Draws what was recorded into the frame buffer. The projection maps pixels to the viewport (all of the frame buffer
     * unless given), or is `projection` when given; `scissor` clips the scissors that were recorded. It does not clear what it draws
     * into: `clear` does. Needs the window: from its init event on.
     */
    public function render(viewport:Rect = null, scissor:Rect = null, projection:Matrix4 = null):void {
      draws = 0;
      uploads = 0;
      if (indexTotal == 0) { return; }
      setup();
      select();
      var vx:int = 0;
      var vy:int = 0;
      var vw:int = targetWidth();
      var vh:int = targetHeight();
      if (viewport != null) {
        vx = int(viewport.x);
        vy = int(viewport.y);
        vw = int(viewport.width);
        vh = int(viewport.height);
        viewportAt(vx, vy, vw, vh);
      }
      var mvp:Matrix4 = projection == null ? new Matrix4().ortho(0, vw, vh, 0, -1, 1) : projection;
      OpenGL.disable(OpenGL.DEPTH_TEST);
      OpenGL.disable(OpenGL.CULL_FACE);
      OpenGL.bindVertexArray(vao);
      OpenGL.bindBuffer(OpenGL.ARRAY_BUFFER, vbo);
      OpenGL.bufferData(OpenGL.ARRAY_BUFFER, vertexTotal * VERTEX_SIZE, verts, OpenGL.STREAM_DRAW);
      OpenGL.bindBuffer(OpenGL.ELEMENT_ARRAY_BUFFER, ibo);
      OpenGL.bufferData(OpenGL.ELEMENT_ARRAY_BUFFER, indexTotal * 4, indices, OpenGL.STREAM_DRAW);
      uploads = vertexTotal * VERTEX_SIZE + indexTotal * 4;
      OpenGL.activeTexture(OpenGL.TEXTURE0);
      var program:Shader = null;
      var bound:int = -1;
      var blending:int = -1;
      var i:int = 0;
      while (i < batches.length) {
        var b:BatcherBatch = BatcherBatch(batches[i]);
        i += 1;
        if (b.count == 0) { continue; }
        var area:Rect = b.clip;
        if (area == null) { area = scissor; }
        else if (scissor != null) { area = intersection(area, scissor); }
        if (area == null) { OpenGL.disable(OpenGL.SCISSOR_TEST); }
        else { scissorAt(int(area.x), int(area.y), int(area.width), int(area.height)); }
        var want:Shader = b.shader == null ? standard : b.shader;
        if (want != program) {
          program = want;
          OpenGL.useProgram(program.program);
          program.setMatrix("mvp", mvp);
          program.setInt("tex", 0);
        }
        if (b.blend != blending) {
          blending = b.blend;
          blendMode(blending);
        }
        var id:int = b.texture == null ? white.id : b.texture.id;
        if (id != bound) {
          bound = id;
          OpenGL.bindTexture(OpenGL.TEXTURE_2D, id);
        }
        OpenGL.drawElements(b.primitive, b.count, OpenGL.UNSIGNED_INT, b.first * 4);
        draws += 1;
      }
      OpenGL.bindVertexArray(0);
      OpenGL.useProgram(0);
      OpenGL.disable(OpenGL.SCISSOR_TEST);
      OpenGL.disable(OpenGL.BLEND);
    }

    // transform

    /** Saves the transform. */
    public function push():void {
      if (pushed == saved.length) { saved.push(new Matrix()); }
      saved[pushed].copy(matrix);
      pushed += 1;
    }

    /** Restores the saved transform. Throws an Error when nothing was saved. */
    public function pop():void {
      if (pushed == 0) { throw new Error("pop without push"); }
      pushed -= 1;
      matrix.copy(saved[pushed]);
    }

    /** Removes the transform. */
    public function resetTransform():void { matrix.identity(); }
    /** Moves what is drawn next. */
    public function translate(x:Number, y:Number):void { matrix.translate(x, y); }
    /** Rotates what is drawn next by `angle` radians around the origin. */
    public function rotate(angle:Number):void { matrix.rotate(angle); }
    /** Scales what is drawn next. */
    public function scale(x:Number, y:Number):void { matrix.scale(x, y); }

    // state

    /** Selects how what is drawn next is mixed into the frame (`BLEND_*`) until `popBlend`. */
    public function pushBlend(mode:int):void {
      blends.push(blend);
      blend = mode;
      dirty = true;
    }

    /** Goes back to the blend mode before the last `pushBlend`. */
    public function popBlend():void {
      blend = blends.pop();
      dirty = true;
    }

    /** Restricts what is drawn next to a rectangle of the target, in pixels (the transform does not apply) until `popScissor`. */
    public function pushScissor(x:Number, y:Number, w:Number, h:Number):void {
      clips.push(clip);
      clip = new Rect(x, y, w, h);
      dirty = true;
    }

    /** Goes back to the scissor before the last `pushScissor`. */
    public function popScissor():void {
      clip = clips.pop();
      dirty = true;
    }

    /**
     * Draws what comes next with a `Shader` (null is the standard one) until `popShader`. A shader for the batcher takes the vertex
     * stage `VERTEX_SHADER` (or one with the same inputs and outputs), has `uniform sampler2D tex` and gets `mvp` set by `render`.
     * Its other uniforms are the shader's own, set on it before `render` (setting one makes its program the one in use): what is drawn
     * with it has the values it has then, so a shader that must have two values in a frame is two shaders.
     */
    public function pushShader(program:Shader):void {
      shaders.push(shader);
      shader = program;
      dirty = true;
    }

    /** Goes back to the shader before the last `pushShader`. */
    public function popShader():void {
      shader = shaders.pop();
      dirty = true;
    }

    /** Selects how the textures of what is drawn next are used (`NORMAL`, `WASH` or `FILL`) until `popMode`. */
    public function pushMode(m:int):void {
      modes.push(mode);
      mode = m;
    }

    /** Goes back to the mode before the last `pushMode`. */
    public function popMode():void { mode = modes.pop(); }

    // color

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
      packed = pack(r, g, b, a);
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

    // filled shapes

    /** Filled rectangle. */
    public function rect(x:Number, y:Number, w:Number, h:Number):void {
      quadPacked(x, y, x + w, y, x + w, y + h, x, y + h, packed, packed, packed, packed);
    }

    /** Filled rectangle with the corners colored (top-left, top-right, bottom-right, bottom-left); the current color is kept. */
    public function gradientRect(x:Number, y:Number, w:Number, h:Number, topLeft:*, topRight:*, bottomRight:*, bottomLeft:*):void {
      quadPacked(x, y, x + w, y, x + w, y + h, x, y + h, shade(topLeft), shade(topRight), shade(bottomRight), shade(bottomLeft));
    }

    /** Filled quad (a convex one, its corners in order) with the current color. */
    public function quad(x0:Number, y0:Number, x1:Number, y1:Number, x2:Number, y2:Number, x3:Number, y3:Number):void {
      quadPacked(x0, y0, x1, y1, x2, y2, x3, y3, packed, packed, packed, packed);
    }

    /** Filled quad with each corner colored (a `Color`); the current color is kept. */
    public function gradientQuad(x0:Number, y0:Number, x1:Number, y1:Number, x2:Number, y2:Number, x3:Number, y3:Number,
        c0:*, c1:*, c2:*, c3:*):void {
      quadPacked(x0, y0, x1, y1, x2, y2, x3, y3, shade(c0), shade(c1), shade(c2), shade(c3));
    }

    /** Filled rectangle with rounded corners of radius `radius`. */
    public function roundRect(x:Number, y:Number, w:Number, h:Number, radius:Number, segments:int = 0):void {
      fan(x + w / 2, y + h / 2, roundRectPoints(x, y, w, h, radius, segments));
    }

    /** Filled triangle. */
    public function triangle(x1:Number, y1:Number, x2:Number, y2:Number, x3:Number, y3:Number):void {
      trianglePacked(x1, y1, x2, y2, x3, y3, packed, packed, packed);
    }

    /** Filled triangle with each corner colored (a `Color`); the current color is kept. */
    public function gradientTriangle(x1:Number, y1:Number, x2:Number, y2:Number, x3:Number, y3:Number, c1:*, c2:*, c3:*):void {
      trianglePacked(x1, y1, x2, y2, x3, y3, shade(c1), shade(c2), shade(c3));
    }

    /** Filled circle; `segments` 0 picks a number that looks round for the radius. */
    public function circle(cx:Number, cy:Number, radius:Number, segments:int = 0):void {
      ellipse(cx, cy, radius, radius, segments);
    }

    /** Filled ellipse. */
    public function ellipse(cx:Number, cy:Number, rx:Number, ry:Number, segments:int = 0):void {
      var n:int = segments > 0 ? segments : segmentsFor(Math.max(rx, ry));
      var pts:Vector.<Number> = new Vector.<Number>();
      arc(cx, cy, rx, ry, 0, Math.PI * 2, n, pts, false);
      fan(cx, cy, pts);
    }

    /** Filled pie slice from angle `from` to `to` (radians, clockwise from the right). */
    public function pie(cx:Number, cy:Number, radius:Number, from:Number, to:Number, segments:int = 0):void {
      var n:int = segments > 0 ? segments : Math.max(2, int(segmentsFor(radius) * Math.abs(to - from) / (Math.PI * 2)));
      var pts:Vector.<Number> = new Vector.<Number>();
      arc(cx, cy, radius, radius, from, to, n, pts, true);
      prepare(null, OpenGL.TRIANGLES, FILL);
      var count:int = pts.length / 2;
      reserve(count + 1, (count - 1) * 3);
      put(cx, cy, 0, 0, packed);
      for (var i:int = 0; i < count; i++) { put(pts[i * 2], pts[i * 2 + 1], 0, 0, packed); }
      for (var j:int = 1; j < count; j++) {
        index(0);
        index(j);
        index(j + 1);
      }
    }

    /** Filled circle with a color at the center and another at the edge (`Color`s); the current color is kept. */
    public function gradientCircle(cx:Number, cy:Number, radius:Number, center:Color, edge:Color, segments:int = 0):void {
      var n:int = segments > 0 ? segments : segmentsFor(radius);
      var pts:Vector.<Number> = new Vector.<Number>();
      arc(cx, cy, radius, radius, 0, Math.PI * 2, n, pts, false);
      prepare(null, OpenGL.TRIANGLES, FILL);
      var count:int = pts.length / 2;
      reserve(count + 1, count * 3);
      put(cx, cy, 0, 0, shade(center));
      var rim:int = shade(edge);
      for (var i:int = 0; i < count; i++) { put(pts[i * 2], pts[i * 2 + 1], 0, 0, rim); }
      for (var j:int = 0; j < count; j++) {
        index(0);
        index(1 + j);
        index(1 + (j + 1) % count);
      }
    }

    /** Filled convex polygon from a flat list of coordinates: [x0, y0, x1, y1, ...]. */
    public function polygon(points:Array):void {
      var n:int = points.length / 2;
      if (n < 3) { return; }
      var cx:Number = 0;
      var cy:Number = 0;
      for (var i:int = 0; i < n; i++) {
        cx += points[i * 2];
        cy += points[i * 2 + 1];
      }
      fan(cx / n, cy / n, numbers(points));
    }

    // lines and outlines

    /** A point of the current line width. */
    public function point(x:Number, y:Number):void {
      var h:Number = Math.max(thickness, 1) / 2;
      rect(x - h, y - h, h * 2, h * 2);
    }

    /** Line segment. */
    public function line(x1:Number, y1:Number, x2:Number, y2:Number):void {
      path(new <Number>[x1, y1, x2, y2], false);
    }

    /** Dashed line: `dash` pixels drawn, `dash` skipped, starting `offset` pixels into the pattern. */
    public function lineDashed(x1:Number, y1:Number, x2:Number, y2:Number, dash:Number, offset:Number = 0):void {
      var dx:Number = x2 - x1;
      var dy:Number = y2 - y1;
      var len:Number = Math.sqrt(dx * dx + dy * dy);
      if (len == 0 || dash <= 0) { return; }
      dx /= len;
      dy /= len;
      var at:Number = -(offset % (dash * 2));
      while (at < len) {
        var from:Number = Math.max(at, 0);
        var to:Number = Math.min(at + dash, len);
        if (to > from) { line(x1 + dx * from, y1 + dy * from, x1 + dx * to, y1 + dy * to); }
        at += dash * 2;
      }
    }

    /** Connected segments through a flat list of coordinates; `closed` also joins the last point to the first. */
    public function polyline(points:Array, closed:Boolean = false):void {
      path(numbers(points), closed);
    }

    /** Outline of a polygon. */
    public function polygonLines(points:Array):void {
      path(numbers(points), true);
    }

    /** Rectangle outline. */
    public function rectLines(x:Number, y:Number, w:Number, h:Number):void {
      if (thickness <= 1) {
        path(new <Number>[x, y, x + w, y, x + w, y + h, x, y + h], true);
        return;
      }
      var t:Number = thickness / 2;
      rect(x - t, y - t, w + thickness, thickness);
      rect(x - t, y + h - t, w + thickness, thickness);
      rect(x - t, y + t, thickness, h - thickness);
      rect(x + w - t, y + t, thickness, h - thickness);
    }

    /** Dashed rectangle outline: see `lineDashed`. */
    public function rectDashed(x:Number, y:Number, w:Number, h:Number, dash:Number, offset:Number = 0):void {
      lineDashed(x, y, x + w, y, dash, offset);
      lineDashed(x + w, y, x + w, y + h, dash, offset + w);
      lineDashed(x + w, y + h, x, y + h, dash, offset + w + h);
      lineDashed(x, y + h, x, y, dash, offset + w * 2 + h);
    }

    /** Outline of a rectangle with rounded corners. */
    public function roundRectLines(x:Number, y:Number, w:Number, h:Number, radius:Number, segments:int = 0):void {
      path(roundRectPoints(x, y, w, h, radius, segments), true);
    }

    /** Triangle outline. */
    public function triangleLines(x1:Number, y1:Number, x2:Number, y2:Number, x3:Number, y3:Number):void {
      path(new <Number>[x1, y1, x2, y2, x3, y3], true);
    }

    /** Quad outline. */
    public function quadLines(x0:Number, y0:Number, x1:Number, y1:Number, x2:Number, y2:Number, x3:Number, y3:Number):void {
      path(new <Number>[x0, y0, x1, y1, x2, y2, x3, y3], true);
    }

    /** Circle outline. */
    public function circleLines(cx:Number, cy:Number, radius:Number, segments:int = 0):void {
      ellipseLines(cx, cy, radius, radius, segments);
    }

    /** Ellipse outline. */
    public function ellipseLines(cx:Number, cy:Number, rx:Number, ry:Number, segments:int = 0):void {
      var n:int = segments > 0 ? segments : segmentsFor(Math.max(rx, ry));
      var pts:Vector.<Number> = new Vector.<Number>();
      arc(cx, cy, rx, ry, 0, Math.PI * 2, n, pts, false);
      path(pts, true);
    }

    /** Arc outline from angle `from` to `to` (radians, clockwise from the right). */
    public function arcLines(cx:Number, cy:Number, radius:Number, from:Number, to:Number, segments:int = 0):void {
      var n:int = segments > 0 ? segments : Math.max(2, int(segmentsFor(radius) * Math.abs(to - from) / (Math.PI * 2)));
      var pts:Vector.<Number> = new Vector.<Number>();
      arc(cx, cy, radius, radius, from, to, n, pts, true);
      path(pts, false);
    }

    /** Two colors in squares of `cell` pixels over a rectangle: the first in the top-left one. */
    public function checkered(x:Number, y:Number, w:Number, h:Number, cell:Number, first:Color, second:Color):void {
      var r:Number = red;
      var g:Number = green;
      var b:Number = blue;
      var a:Number = alpha;
      setColor(second);
      rect(x, y, w, h);
      setColor(first);
      var row:int = 0;
      for (var cy:Number = 0; cy < h; cy += cell) {
        var column:int = 0;
        for (var cx:Number = 0; cx < w; cx += cell) {
          if ((row + column) % 2 == 0) { rect(x + cx, y + cy, Math.min(cell, w - cx), Math.min(cell, h - cy)); }
          column += 1;
        }
        row += 1;
      }
      color(r, g, b, a);
    }

    // images

    /** Draws the texture `tex` with its top-left corner at (x, y), scaled by `scale`. */
    public function texture(tex:Texture, x:Number, y:Number, scale:Number = 1):void {
      textureRect(tex, 0, 0, tex.width, tex.height, x, y, tex.width * scale, tex.height * scale);
    }

    /** Draws the part (sx, sy, sw, sh) of `tex` at (x, y), scaled by `scale`. */
    public function textureRegion(tex:Texture, sx:Number, sy:Number, sw:Number, sh:Number, x:Number, y:Number, scale:Number = 1):void {
      textureRect(tex, sx, sy, sw, sh, x, y, sw * scale, sh * scale);
    }

    /** Stretches the part (sx, sy, sw, sh) of `tex` over the rectangle (dx, dy, dw, dh); a negative size mirrors it. */
    public function textureRect(tex:Texture, sx:Number, sy:Number, sw:Number, sh:Number, dx:Number, dy:Number, dw:Number, dh:Number):void {
      prepare(tex, OpenGL.TRIANGLES, mode);
      reserve(4, 6);
      texQuad(tex, sx, sy, sw, sh, dx, dy, dw, dh);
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
      prepare(tex, OpenGL.TRIANGLES, mode);
      for (var j:int = 0; j < 3; j++) {
        for (var i:int = 0; i < 3; i++) {
          if (sws[i] > 0 && shs[j] > 0 && dws[i] > 0 && dhs[j] > 0) {
            reserve(4, 6);
            texQuad(tex, sxs[i], sys[j], sws[i], shs[j], dxs[i], dys[j], dws[i], dhs[j]);
          }
        }
      }
    }

    /** Draws the part `source` (in pixels) of `tex` with its top-left corner at (x, y), in the current color and mode. */
    public function image(tex:Texture, source:Rect, x:Number, y:Number):void {
      imageQuad(tex, source, x, y, source.width, source.height, false);
    }

    /**
     * Draws the part `source` of `tex` as an image that was trimmed: `frame` is the untrimmed bounds, in the pixels of its own corner,
     * with the offset of the trimmed part in it (negative, as `Atlas` gives it; null for none). The frame's top-left corner is at
     * (x, y), and the image is turned by `rotation` radians and scaled (by `scaleX` and `scaleY`) around the point (originX, originY)
     * of the frame; a `flipX` mirrors it.
     */
    public function imageEx(tex:Texture, source:Rect, frame:Rect, x:Number, y:Number, originX:Number = 0, originY:Number = 0,
        scaleX:Number = 1, scaleY:Number = 1, rotation:Number = 0, flipX:Boolean = false):void {
      var fx:Number = frame == null ? 0 : frame.x;
      var fy:Number = frame == null ? 0 : frame.y;
      if (originX == 0 && originY == 0 && scaleX == 1 && scaleY == 1 && rotation == 0) {
        imageQuad(tex, source, x - fx, y - fy, source.width, source.height, flipX);
        return;
      }
      push();
      translate(x, y);
      if (rotation != 0) { rotate(rotation); }
      if (scaleX != 1 || scaleY != 1) { scale(scaleX, scaleY); }
      translate(-originX, -originY);
      imageQuad(tex, source, -fx, -fy, source.width, source.height, flipX);
      pop();
    }

    // text

    /** Sets the font `print` draws with, `Font.standard()` until it is set (`null` goes back to it). */
    public function setFont(f:Font):void {
      textFont = f;
    }

    /** Draws `text` with the top-left corner at (x, y), in the font set by `setFont`; "\n" starts a new line. */
    public function print(text:String, x:Number, y:Number, scale:Number = 1):void {
      lines(textFont == null ? Font.standard() : textFont, text, x, y, scale);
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

    /** Draws the windows of a finished `GUI` frame (its `commands`). The color, line width and scissor are restored afterwards. */
    public function gui(g:GUI):void {
      var r:Number = red;
      var gr:Number = green;
      var b:Number = blue;
      var a:Number = alpha;
      var w:Number = thickness;
      var outer:Rect = clip;
      var list:Array = g.commands;
      for (var i:int = 0; i < list.length; i++) {
        var c:Command = Command(list[i]);
        if (c.type == Command.CLIP) {
          clip = c.w > 1000000 ? outer : new Rect(int(c.x), int(c.y), int(c.w), int(c.h));
          dirty = true;
        } else if (c.type == Command.RECT) {
          setColor(c.color);
          if (c.radius > 0) { roundRect(c.x, c.y, c.w, c.h, Math.min(c.radius, Math.min(c.w, c.h) / 2), 6); }
          else { rect(c.x, c.y, c.w, c.h); }
        } else if (c.type == Command.TEXT) {
          setColor(c.color);
          lines(c.font, c.text, c.x, c.y, c.scale);
        } else if (c.type == Command.ICON) {
          setColor(c.color);
          icon(c);
        }
      }
      clip = outer;
      dirty = true;
      color(r, gr, b, a);
      thickness = w;
    }

    /** Frees the texture the batcher made for a font (it is made again if the font is drawn again). Do it when nothing recorded uses it: after `render`, or after `clear`. */
    public function unload(font:Font):void {
      var i:int = fonts.indexOf(font);
      if (i < 0) { return; }
      Texture(atlases[i]).dispose();
      fonts.splice(i, 1);
      atlases.splice(i, 1);
    }

    // recording

    // makes the open batch the one for the state and `texture` (0: any), cutting a new one when it differs; `use` is the mode of the vertices
    private function prepare(texture:Texture, primitive:int, use:int):void {
      bits = BITS[use];
      var b:BatcherBatch = open;
      if (!dirty && b != null && b.primitive == primitive && (texture == null || b.texture == texture)) { return; }
      dirty = false;
      var same:Boolean = b != null && b.primitive == primitive && b.blend == blend && sameClip(b.clip, clip) && b.shader == shader;
      if (same && texture != null && b.texture != null && b.texture != texture) { same = false; }
      if (same) {
        if (texture != null && b.texture == null) { b.texture = texture; }
        return;
      }
      if (b == null || b.count > 0) {
        b = new BatcherBatch();
        batches.push(b);
        open = b;
      }
      b.shader = shader;
      b.blend = blend;
      b.texture = texture;
      b.clip = clip;
      b.primitive = primitive;
      b.first = indexTotal;
    }

    private function sameClip(a:Rect, b:Rect):Boolean {
      if (a == null || b == null) { return a == b; }
      return a.x == b.x && a.y == b.y && a.width == b.width && a.height == b.height;
    }

    // makes the frame buffer the one drawn into, the viewport all of it and the scissor off
    private function select():void {
      if (target != null && target.id == 0) { throw new Error("the frame buffer was disposed"); }
      OpenGL.bindFramebuffer(OpenGL.FRAMEBUFFER, target == null ? 0 : target.id);
      OpenGL.viewport(0, 0, targetWidth(), targetHeight());
      OpenGL.disable(OpenGL.SCISSOR_TEST);
    }

    private function targetWidth():int { return target == null ? Window.width : target.width; }
    private function targetHeight():int { return target == null ? Window.height : target.height; }

    // the viewport and the scissor in pixels, the origin at the top-left corner of what is drawn into
    private function viewportAt(x:int, y:int, w:int, h:int):void { OpenGL.viewport(x, targetHeight() - y - h, w, h); }

    private function scissorAt(x:int, y:int, w:int, h:int):void {
      OpenGL.enable(OpenGL.SCISSOR_TEST);
      OpenGL.scissor(x, targetHeight() - y - h, w, h);
    }

    // how what is drawn mixes into what is there: one of the `BLEND_*` modes
    private function blendMode(mode:int):void {
      if (mode == BLEND_NONE) {
        OpenGL.disable(OpenGL.BLEND);
        return;
      }
      OpenGL.enable(OpenGL.BLEND);
      OpenGL.blendEquationSeparate(mode == BLEND_SUBTRACT ? OpenGL.FUNC_REVERSE_SUBTRACT : OpenGL.FUNC_ADD, OpenGL.FUNC_ADD);
      if (mode == BLEND_PREMULTIPLIED) { OpenGL.blendFuncSeparate(OpenGL.ONE, OpenGL.ONE_MINUS_SRC_ALPHA, OpenGL.ONE, OpenGL.ONE_MINUS_SRC_ALPHA); }
      else if (mode == BLEND_ADD) { OpenGL.blendFuncSeparate(OpenGL.SRC_ALPHA, OpenGL.ONE, OpenGL.ONE, OpenGL.ONE_MINUS_SRC_ALPHA); }
      else if (mode == BLEND_SUBTRACT) { OpenGL.blendFuncSeparate(OpenGL.SRC_ALPHA, OpenGL.ONE, OpenGL.ZERO, OpenGL.ONE); }
      else if (mode == BLEND_MULTIPLY) { OpenGL.blendFuncSeparate(OpenGL.DST_COLOR, OpenGL.ONE_MINUS_SRC_ALPHA, OpenGL.ONE, OpenGL.ONE_MINUS_SRC_ALPHA); }
      else if (mode == BLEND_SCREEN) { OpenGL.blendFuncSeparate(OpenGL.ONE, OpenGL.ONE_MINUS_SRC_COLOR, OpenGL.ONE, OpenGL.ONE_MINUS_SRC_ALPHA); }
      else { OpenGL.blendFuncSeparate(OpenGL.SRC_ALPHA, OpenGL.ONE_MINUS_SRC_ALPHA, OpenGL.ONE, OpenGL.ONE_MINUS_SRC_ALPHA); }
    }

    // makes what drawing needs, the first time: the standard shader, a white pixel for the shapes, the buffers and how a vertex is laid out
    private function setup():void {
      if (white == null) {
        var pixel:int = memAlloc(4);
        __memStoreI32(pixel, -1);
        white = new Texture(pixel, 1, 1);
        memFree(pixel);
      }
      if (standard == null) { standard = new Shader(VERTEX_SHADER, FRAGMENT_SHADER); }
      if (vao != 0) { return; }
      vao = OpenGL.genVertexArray();
      vbo = OpenGL.genBuffer();
      ibo = OpenGL.genBuffer();
      OpenGL.bindVertexArray(vao);
      OpenGL.bindBuffer(OpenGL.ARRAY_BUFFER, vbo);
      OpenGL.bindBuffer(OpenGL.ELEMENT_ARRAY_BUFFER, ibo);
      OpenGL.enableVertexAttribArray(0);
      OpenGL.vertexAttribPointer(0, 2, OpenGL.FLOAT, 0, VERTEX_SIZE, 0);
      OpenGL.enableVertexAttribArray(1);
      OpenGL.vertexAttribPointer(1, 2, OpenGL.FLOAT, 0, VERTEX_SIZE, 8);
      OpenGL.enableVertexAttribArray(2);
      OpenGL.vertexAttribPointer(2, 4, OpenGL.UNSIGNED_BYTE, 1, VERTEX_SIZE, 16);
      OpenGL.enableVertexAttribArray(3);
      OpenGL.vertexAttribPointer(3, 4, OpenGL.UNSIGNED_BYTE, 1, VERTEX_SIZE, 20);
      OpenGL.bindVertexArray(0);
    }

    // makes room for a group of vertices and indices, and starts it
    private function reserve(vertexCount:int, indexCount:int):void {
      if (vertexTotal + vertexCount > vertsCapacity) {
        var vc:int = vertsCapacity == 0 ? 1024 : vertsCapacity * 2;
        while (vc < vertexTotal + vertexCount) { vc *= 2; }
        var nv:int = memAlloc(vc * VERTEX_SIZE);
        if (vertexTotal > 0) { __memCopy(nv, verts, vertexTotal * VERTEX_SIZE); }
        memFree(verts);
        verts = nv;
        vertsCapacity = vc;
      }
      if (indexTotal + indexCount > indicesCapacity) {
        var ic:int = indicesCapacity == 0 ? 2048 : indicesCapacity * 2;
        while (ic < indexTotal + indexCount) { ic *= 2; }
        var ni:int = memAlloc(ic * 4);
        if (indexTotal > 0) { __memCopy(ni, indices, indexTotal * 4); }
        memFree(indices);
        indices = ni;
        indicesCapacity = ic;
      }
      base = vertexTotal;
    }

    // adds a vertex, moved by the transform
    private function put(x:Number, y:Number, u:Number, v:Number, rgba:int):void {
      var at:int = verts + vertexTotal * VERTEX_SIZE;
      __memStoreF32(at, matrix.a * x + matrix.c * y + matrix.tx);
      __memStoreF32(at + 4, matrix.b * x + matrix.d * y + matrix.ty);
      __memStoreF32(at + 8, u);
      __memStoreF32(at + 12, v);
      __memStoreI32(at + 16, rgba);
      __memStoreI32(at + 20, bits);
      vertexTotal += 1;
    }

    // adds an index of the group being built: its number among the group's vertices
    private function index(k:int):void {
      __memStoreI32(indices + indexTotal * 4, base + k);
      indexTotal += 1;
      open.count += 1;
    }

    private function quadIndices():void {
      var at:int = indices + indexTotal * 4;
      __memStoreI32(at, base);
      __memStoreI32(at + 4, base + 1);
      __memStoreI32(at + 8, base + 2);
      __memStoreI32(at + 12, base);
      __memStoreI32(at + 16, base + 2);
      __memStoreI32(at + 20, base + 3);
      indexTotal += 6;
      open.count += 6;
    }

    private function quadPacked(x0:Number, y0:Number, x1:Number, y1:Number, x2:Number, y2:Number, x3:Number, y3:Number,
        c0:int, c1:int, c2:int, c3:int):void {
      prepare(null, OpenGL.TRIANGLES, FILL);
      reserve(4, 6);
      put(x0, y0, 0, 0, c0);
      put(x1, y1, 0, 0, c1);
      put(x2, y2, 0, 0, c2);
      put(x3, y3, 0, 0, c3);
      quadIndices();
    }

    private function trianglePacked(x1:Number, y1:Number, x2:Number, y2:Number, x3:Number, y3:Number, c1:int, c2:int, c3:int):void {
      prepare(null, OpenGL.TRIANGLES, FILL);
      reserve(3, 3);
      put(x1, y1, 0, 0, c1);
      put(x2, y2, 0, 0, c2);
      put(x3, y3, 0, 0, c3);
      index(0);
      index(1);
      index(2);
    }

    // a `Color`, or an int already packed
    private function shade(c:*):int {
      return c is Color ? pack(c.r, c.g, c.b, c.a) : int(c);
    }

    private function pack(r:Number, g:Number, b:Number, a:Number):int {
      return byte(r) | (byte(g) << 8) | (byte(b) << 16) | (byte(a) << 24);
    }

    private function byte(component:Number):int {
      var n:int = int(component * 255 + 0.5);
      return n < 0 ? 0 : (n > 255 ? 255 : n);
    }

    private function intersection(a:Rect, b:Rect):Rect {
      var x0:Number = Math.max(a.x, b.x);
      var y0:Number = Math.max(a.y, b.y);
      var x1:Number = Math.min(a.right, b.right);
      var y1:Number = Math.min(a.bottom, b.bottom);
      return new Rect(x0, y0, Math.max(0, x1 - x0), Math.max(0, y1 - y0));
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
      var tex:Texture = new Texture(font.image.data.pointer, font.image.width, font.image.height, true);
      fonts.push(font);
      atlases.push(tex);
      return tex;
    }

    private function lines(f:Font, text:String, x:Number, y:Number, scale:Number):void {
      if (text.indexOf("\n") < 0) {
        run(f, text, x, y, scale);
        return;
      }
      var parts:Array = text.split("\n");
      for (var i:int = 0; i < parts.length; i++) {
        run(f, String(parts[i]), x, y + i * f.lineHeight * scale, scale);
      }
    }

    private function textPass(t:Text, x:Number, y:Number):void {
      for (var i:int = 0; i < t.lineCount; i++) {
        run(t.font, t.line(i), x + t.lineOffset(i), y + i * t.font.lineHeight * t.scale, t.scale);
      }
    }

    private function run(font:Font, line:String, x:Number, y:Number, scale:Number):void {
      if (line.length == 0) { return; }
      var tex:Texture = atlas(font);
      var iw:Number = 1 / font.image.width;
      var ih:Number = 1 / font.image.height;
      if (scale == 1) {
        x = Math.round(x);
        y = Math.round(y);
      }
      prepare(tex, OpenGL.TRIANGLES, mode);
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
            reserve(4, 6);
            var x1:Number = x0 + g.width * scale;
            var y1:Number = y0 + g.height * scale;
            var u0:Number = g.x * iw;
            var v0:Number = g.y * ih;
            var u1:Number = (g.x + g.width) * iw;
            var v1:Number = (g.y + g.height) * ih;
            put(x0, y0, u0, v0, packed);
            put(x1, y0, u1, v0, packed);
            put(x1, y1, u1, v1, packed);
            put(x0, y1, u0, v1, packed);
            quadIndices();
          }
          pen += g.xadvance;
        }
        prev = code;
        i += Font.sizeAt(line, i);
      }
    }

    // a textured quad of the part (sx, sy, sw, sh) of `tex` over (dx, dy, dw, dh), after `prepare` and `reserve`
    private function texQuad(tex:Texture, sx:Number, sy:Number, sw:Number, sh:Number, dx:Number, dy:Number, dw:Number, dh:Number):void {
      var u0:Number = sx / tex.width;
      var v0:Number = sy / tex.height;
      var u1:Number = (sx + sw) / tex.width;
      var v1:Number = (sy + sh) / tex.height;
      if (tex.flipped) {
        v0 = 1 - v0;
        v1 = 1 - v1;
      }
      put(dx, dy, u0, v0, packed);
      put(dx + dw, dy, u1, v0, packed);
      put(dx + dw, dy + dh, u1, v1, packed);
      put(dx, dy + dh, u0, v1, packed);
      quadIndices();
    }

    // the quad of the part `source` of `tex`, drawn over (x, y, w, h)
    private function imageQuad(tex:Texture, source:Rect, x:Number, y:Number, w:Number, h:Number, flipX:Boolean):void {
      var u0:Number = source.x / tex.width;
      var u1:Number = (source.x + source.width) / tex.width;
      var v0:Number = source.y / tex.height;
      var v1:Number = (source.y + source.height) / tex.height;
      if (tex.flipped) {
        v0 = 1 - v0;
        v1 = 1 - v1;
      }
      if (flipX) {
        var t:Number = u0;
        u0 = u1;
        u1 = t;
      }
      prepare(tex, OpenGL.TRIANGLES, mode);
      reserve(4, 6);
      put(x, y, u0, v0, packed);
      put(x + w, y, u1, v0, packed);
      put(x + w, y + h, u1, v1, packed);
      put(x, y + h, u0, v1, packed);
      quadIndices();
    }

    // the numbers of an `Array` of coordinates, without boxes
    private function numbers(points:Array):Vector.<Number> {
      var out:Vector.<Number> = new Vector.<Number>(points.length);
      for (var i:int = 0; i < points.length; i++) { out[i] = points[i]; }
      return out;
    }

    private function segmentsFor(radius:Number):int {
      return int(Math.max(12, Math.min(96, Math.ceil(Math.sqrt(radius) * 4))));
    }

    // triangles from (cx, cy) to each pair of neighbors of the closed outline `pts`
    private function fan(cx:Number, cy:Number, pts:Vector.<Number>):void {
      var n:int = pts.length / 2;
      prepare(null, OpenGL.TRIANGLES, FILL);
      reserve(n + 1, n * 3);
      put(cx, cy, 0, 0, packed);
      for (var i:int = 0; i < n; i++) { put(pts[i * 2], pts[i * 2 + 1], 0, 0, packed); }
      for (var j:int = 0; j < n; j++) {
        index(0);
        index(1 + j);
        index(1 + (j + 1) % n);
      }
    }

    // appends the points of an arc; a full turn leaves out the last one (it is the first)
    private function arc(cx:Number, cy:Number, rx:Number, ry:Number, from:Number, to:Number, segments:int, out:Vector.<Number>, closedEnd:Boolean):void {
      var count:int = closedEnd ? segments : segments - 1;
      for (var i:int = 0; i <= count; i++) {
        var a:Number = from + (to - from) * i / segments;
        out.push(cx + Math.cos(a) * rx);
        out.push(cy + Math.sin(a) * ry);
      }
    }

    private function roundRectPoints(x:Number, y:Number, w:Number, h:Number, radius:Number, segments:int):Vector.<Number> {
      var r:Number = Math.max(0, Math.min(radius, Math.min(w, h) / 2));
      var pts:Vector.<Number> = new Vector.<Number>();
      if (r <= 0) { return new <Number>[x, y, x + w, y, x + w, y + h, x, y + h]; }
      var n:int = segments > 0 ? segments : Math.max(4, int(segmentsFor(r) / 4));
      arc(x + r, y + r, r, r, Math.PI, Math.PI * 1.5, n, pts, true);
      arc(x + w - r, y + r, r, r, Math.PI * 1.5, Math.PI * 2, n, pts, true);
      arc(x + w - r, y + h - r, r, r, 0, Math.PI * 0.5, n, pts, true);
      arc(x + r, y + h - r, r, r, Math.PI * 0.5, Math.PI, n, pts, true);
      return pts;
    }

    // a stroke along the points, `thickness` wide, with bevelled joins
    private function path(pts:Vector.<Number>, closed:Boolean):void {
      var n:int = pts.length / 2;
      if (n < 2) { return; }
      var segs:int = closed ? n : n - 1;
      var i:int;
      var j:int;
      if (thickness <= 1) {
        prepare(null, OpenGL.LINES, FILL);
        for (i = 0; i < segs; i++) {
          j = (i + 1) % n;
          reserve(2, 2);
          put(pts[i * 2], pts[i * 2 + 1], 0, 0, packed);
          put(pts[j * 2], pts[j * 2 + 1], 0, 0, packed);
          index(0);
          index(1);
        }
        return;
      }
      var h:Number = thickness / 2;
      prepare(null, OpenGL.TRIANGLES, FILL);
      for (i = 0; i < segs; i++) {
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
          reserve(4, 6);
          put(x1 + nx, y1 + ny, 0, 0, packed);
          put(x2 + nx, y2 + ny, 0, 0, packed);
          put(x2 - nx, y2 - ny, 0, 0, packed);
          put(x1 - nx, y1 - ny, 0, 0, packed);
          quadIndices();
        }
      }
      i = closed ? 0 : 1;
      var last:int = closed ? n : n - 1;
      for (; i < last; i++) {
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
          reserve(6, 6);
          put(vx, vy, 0, 0, packed);
          put(vx + n1x, vy + n1y, 0, 0, packed);
          put(vx + n2x, vy + n2y, 0, 0, packed);
          put(vx, vy, 0, 0, packed);
          put(vx - n1x, vy - n1y, 0, 0, packed);
          put(vx - n2x, vy - n2y, 0, 0, packed);
          for (var k:int = 0; k < 6; k++) { index(k); }
        }
      }
    }
  }
}
