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
  import cherry.gpu.GPU;

  /** Immediate-mode 2D (and a little 3D) drawing on top of GPU. Call GPU.draw() at the end of the frame to flush. */
  public class Draw {
    /** Draws `tex` with its top-left corner at (x, y), scaled by `scale`. */
    public static function texture(tex:Texture, x:Number, y:Number, scale:Number = 1):void {
      GPU.setTexture(tex.id);
      GPU.begin(GPU.QUADS);
      GPU.texCoord2f(0, 0); GPU.vertex2f(x, y);
      GPU.texCoord2f(1, 0); GPU.vertex2f(x + tex.width * scale, y);
      GPU.texCoord2f(1, 1); GPU.vertex2f(x + tex.width * scale, y + tex.height * scale);
      GPU.texCoord2f(0, 1); GPU.vertex2f(x, y + tex.height * scale);
      GPU.end();
      GPU.setTexture(0);
    }

    /** Draws the part (sx, sy, sw, sh) of `tex` at (x, y), scaled by `scale`. */
    public static function textureRegion(tex:Texture, sx:Number, sy:Number, sw:Number, sh:Number, x:Number, y:Number, scale:Number = 1):void {
      var u0:Number = sx / tex.width;
      var v0:Number = sy / tex.height;
      var u1:Number = (sx + sw) / tex.width;
      var v1:Number = (sy + sh) / tex.height;
      GPU.setTexture(tex.id);
      GPU.begin(GPU.QUADS);
      GPU.texCoord2f(u0, v0); GPU.vertex2f(x, y);
      GPU.texCoord2f(u1, v0); GPU.vertex2f(x + sw * scale, y);
      GPU.texCoord2f(u1, v1); GPU.vertex2f(x + sw * scale, y + sh * scale);
      GPU.texCoord2f(u0, v1); GPU.vertex2f(x, y + sh * scale);
      GPU.end();
      GPU.setTexture(0);
    }

    /** Filled rectangle in the current color. */
    public static function rect(x:Number, y:Number, w:Number, h:Number):void {
      GPU.begin(GPU.QUADS);
      GPU.vertex2f(x, y);
      GPU.vertex2f(x + w, y);
      GPU.vertex2f(x + w, y + h);
      GPU.vertex2f(x, y + h);
      GPU.end();
    }

    /** Rectangle outline in the current color. */
    public static function rectLines(x:Number, y:Number, w:Number, h:Number):void {
      GPU.begin(GPU.LINES);
      GPU.vertex2f(x, y); GPU.vertex2f(x + w, y);
      GPU.vertex2f(x + w, y); GPU.vertex2f(x + w, y + h);
      GPU.vertex2f(x + w, y + h); GPU.vertex2f(x, y + h);
      GPU.vertex2f(x, y + h); GPU.vertex2f(x, y);
      GPU.end();
    }

    /** Line segment in the current color. */
    public static function line(x1:Number, y1:Number, x2:Number, y2:Number):void {
      GPU.begin(GPU.LINES);
      GPU.vertex2f(x1, y1);
      GPU.vertex2f(x2, y2);
      GPU.end();
    }

    /** Filled triangle in the current color. */
    public static function triangle(x1:Number, y1:Number, x2:Number, y2:Number, x3:Number, y3:Number):void {
      GPU.begin(GPU.TRIANGLES);
      GPU.vertex2f(x1, y1);
      GPU.vertex2f(x2, y2);
      GPU.vertex2f(x3, y3);
      GPU.end();
    }

    /** Filled circle approximated by `segments` triangles. */
    public static function circle(cx:Number, cy:Number, radius:Number, segments:int = 24):void {
      var step:Number = Math.PI * 2 / segments;
      var i:int = 0;
      GPU.begin(GPU.TRIANGLES);
      while (i < segments) {
        var a0:Number = i * step;
        var a1:Number = (i + 1) * step;
        GPU.vertex2f(cx, cy);
        GPU.vertex2f(cx + Math.cos(a0) * radius, cy + Math.sin(a0) * radius);
        GPU.vertex2f(cx + Math.cos(a1) * radius, cy + Math.sin(a1) * radius);
        i += 1;
      }
      GPU.end();
    }

    /** Unit quad (0,0)-(1,1) with texture coordinates; position it with the GPU matrix. */
    public static function quad():void {
      GPU.begin(GPU.QUADS);
      GPU.texCoord2f(0, 0); GPU.vertex2f(0, 0);
      GPU.texCoord2f(1, 0); GPU.vertex2f(1, 0);
      GPU.texCoord2f(1, 1); GPU.vertex2f(1, 1);
      GPU.texCoord2f(0, 1); GPU.vertex2f(0, 1);
      GPU.end();
    }

    /** Unit cube centered on the origin, with normals; position it with the GPU matrix. */
    public static function cube():void {
      var s:Number = 0.5;
      GPU.begin(GPU.QUADS);
      GPU.normal3f(0, 0, 1);
      GPU.vertex3f(-s, -s, s); GPU.vertex3f(s, -s, s); GPU.vertex3f(s, s, s); GPU.vertex3f(-s, s, s);
      GPU.normal3f(0, 0, -1);
      GPU.vertex3f(-s, s, -s); GPU.vertex3f(s, s, -s); GPU.vertex3f(s, -s, -s); GPU.vertex3f(-s, -s, -s);
      GPU.normal3f(-1, 0, 0);
      GPU.vertex3f(-s, -s, -s); GPU.vertex3f(-s, -s, s); GPU.vertex3f(-s, s, s); GPU.vertex3f(-s, s, -s);
      GPU.normal3f(1, 0, 0);
      GPU.vertex3f(s, -s, s); GPU.vertex3f(s, -s, -s); GPU.vertex3f(s, s, -s); GPU.vertex3f(s, s, s);
      GPU.normal3f(0, 1, 0);
      GPU.vertex3f(-s, s, s); GPU.vertex3f(s, s, s); GPU.vertex3f(s, s, -s); GPU.vertex3f(-s, s, -s);
      GPU.normal3f(0, -1, 0);
      GPU.vertex3f(-s, -s, -s); GPU.vertex3f(s, -s, -s); GPU.vertex3f(s, -s, s); GPU.vertex3f(-s, -s, s);
      GPU.end();
    }
  }
}
