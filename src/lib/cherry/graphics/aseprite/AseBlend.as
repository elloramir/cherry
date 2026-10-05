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

package cherry.graphics.aseprite {
  /** Blend modes of Aseprite layers, on straight (non premultiplied) 8 bit RGBA. */
  internal class AseBlend {
    /** Red, green and blue (0 to 255) left by blendRgb. */
    internal static var rr:Number;
    internal static var rg:Number;
    internal static var rb:Number;

    /** Composites one source pixel (sr, sg, sb, sa) over the destination pixel stored at `dst`. */
    public static function over(dst:int, sr:int, sg:int, sb:int, sa:Number, mode:int):void {
      var ba:int = mem_load_u8(dst + 3);
      if (sa <= 0) { return; }
      if (ba == 0) {
        mem_store_u8(dst, sr);
        mem_store_u8(dst + 1, sg);
        mem_store_u8(dst + 2, sb);
        mem_store_u8(dst + 3, Math.round(sa));
        return;
      }
      var cr:Number = mem_load_u8(dst);
      var cg:Number = mem_load_u8(dst + 1);
      var cb:Number = mem_load_u8(dst + 2);
      var tr:Number = sr;
      var tg:Number = sg;
      var tb:Number = sb;
      if (mode != 0) {
        blendRgb(mode, cr, cg, cb, sr, sg, sb);
        tr = sr + (rr - sr) * ba / 255;
        tg = sg + (rg - sg) * ba / 255;
        tb = sb + (rb - sb) * ba / 255;
      }
      var ra:Number = sa + ba - sa * ba / 255;
      var k:Number = sa / ra;
      mem_store_u8(dst, Math.round(cr + (tr - cr) * k));
      mem_store_u8(dst + 1, Math.round(cg + (tg - cg) * k));
      mem_store_u8(dst + 2, Math.round(cb + (tb - cb) * k));
      mem_store_u8(dst + 3, Math.round(ra));
    }

    private static function separable(mode:int, b:Number, s:Number):Number {
      var x:Number = b / 255;
      var y:Number = s / 255;
      var r:Number;
      var d:Number;
      switch (mode) {
        case 1: r = x * y; break;
        case 2: r = x + y - x * y; break;
        case 3: r = y <= 0.5 ? x * 2 * y : 1 - (1 - x) * (1 - (2 * y - 1)); break;
        case 4: r = Math.min(x, y); break;
        case 5: r = Math.max(x, y); break;
        case 6: r = x == 0 ? 0 : (y >= 1 ? 1 : Math.min(1, x / (1 - y))); break;
        case 7: r = x >= 1 ? 1 : (y <= 0 ? 0 : 1 - Math.min(1, (1 - x) / y)); break;
        case 8: r = x <= 0.5 ? y * 2 * x : 1 - (1 - y) * (1 - (2 * x - 1)); break;
        case 9:
          if (y <= 0.5) { r = x - (1 - 2 * y) * x * (1 - x); }
          else {
            d = x <= 0.25 ? ((16 * x - 12) * x + 4) * x : Math.sqrt(x);
            r = x + (2 * y - 1) * (d - x);
          }
          break;
        case 10: r = Math.abs(x - y); break;
        case 11: r = x + y - 2 * x * y; break;
        case 16: r = Math.min(1, x + y); break;
        case 17: r = Math.max(0, x - y); break;
        case 18: r = x == 0 ? 0 : (y == 0 ? 1 : Math.min(1, x / y)); break;
        default: r = y; break;
      }
      return r * 255;
    }

    private static function lum(r:Number, g:Number, b:Number):Number { return 0.3 * r + 0.59 * g + 0.11 * b; }

    private static function sat(r:Number, g:Number, b:Number):Number {
      return Math.max(r, Math.max(g, b)) - Math.min(r, Math.min(g, b));
    }

    private static function clip():void {
      var l:Number = lum(rr, rg, rb);
      var n:Number = Math.min(rr, Math.min(rg, rb));
      var x:Number = Math.max(rr, Math.max(rg, rb));
      if (n < 0) {
        rr = l + (rr - l) * l / (l - n);
        rg = l + (rg - l) * l / (l - n);
        rb = l + (rb - l) * l / (l - n);
      }
      if (x > 1) {
        rr = l + (rr - l) * (1 - l) / (x - l);
        rg = l + (rg - l) * (1 - l) / (x - l);
        rb = l + (rb - l) * (1 - l) / (x - l);
      }
    }

    private static function setLum(r:Number, g:Number, b:Number, l:Number):void {
      var d:Number = l - lum(r, g, b);
      rr = r + d;
      rg = g + d;
      rb = b + d;
      clip();
    }

    private static function setSat(r:Number, g:Number, b:Number, s:Number):void {
      var mx:Number = Math.max(r, Math.max(g, b));
      var mn:Number = Math.min(r, Math.min(g, b));
      if (mx > mn) {
        rr = (r - mn) * s / (mx - mn);
        rg = (g - mn) * s / (mx - mn);
        rb = (b - mn) * s / (mx - mn);
      } else {
        rr = 0;
        rg = 0;
        rb = 0;
      }
    }

    /** The blend of backdrop (br, bg, bb) and source (sr, sg, sb) for `mode`, in rr, rg and rb. */
    public static function blendRgb(mode:int, br:Number, bg:Number, bb:Number, sr:Number, sg:Number, sb:Number):void {
      if (mode < 12 || mode > 15) {
        rr = separable(mode, br, sr);
        rg = separable(mode, bg, sg);
        rb = separable(mode, bb, sb);
        return;
      }
      var cbr:Number = br / 255;
      var cbg:Number = bg / 255;
      var cbb:Number = bb / 255;
      var csr:Number = sr / 255;
      var csg:Number = sg / 255;
      var csb:Number = sb / 255;
      if (mode == 12) {
        setSat(csr, csg, csb, sat(cbr, cbg, cbb));
        setLum(rr, rg, rb, lum(cbr, cbg, cbb));
      } else if (mode == 13) {
        setSat(cbr, cbg, cbb, sat(csr, csg, csb));
        setLum(rr, rg, rb, lum(cbr, cbg, cbb));
      } else if (mode == 14) {
        setLum(csr, csg, csb, lum(cbr, cbg, cbb));
      } else {
        setLum(cbr, cbg, cbb, lum(csr, csg, csb));
      }
      rr = rr * 255;
      rg = rg * 255;
      rb = rb * 255;
    }
  }
}
