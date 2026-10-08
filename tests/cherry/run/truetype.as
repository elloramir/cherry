package {
  import cherry.graphics.font.Font;
  import cherry.graphics.font.Glyph;
  import cherry.graphics.font.TrueType;
  import cherry.graphics.image.Image;
  import cherry.test.Assert;

  public class Main {
    // how many pixels of the glyph's rectangle in the atlas are fully covered, and how many are not covered at all
    private function coverage(font:Font, g:Glyph):String {
      var full:int = 0;
      var none:int = 0;
      for (var y:int = g.y; y < g.y + g.height; y++) {
        for (var x:int = g.x; x < g.x + g.width; x++) {
          var alpha:int = font.image.data[(y * font.image.width + x) * 4 + 3];
          if (alpha == 255) { full += 1; }
          if (alpha == 0) { none += 1; }
        }
      }
      return full + "," + none;
    }

    public function Main() {
      var tt:TrueType = TrueType.load("tests/cherry/data/dogica.ttf");
      Assert.eq("units per em", 800, tt.unitsPerEm);
      Assert.eq("ascent", 700, tt.ascent);
      Assert.isTrue("the font has glyphs", tt.glyphCount > 200);
      Assert.isTrue("A has a glyph", tt.glyphIndex(65) != 0);
      Assert.isTrue("and so does the euro sign (a character past ASCII)", tt.glyphIndex(0x20AC) != 0);
      Assert.eq("a character the font lacks is the missing glyph", 0, tt.glyphIndex(0x4E2D));
      Assert.eq("the advance of a letter", 800, tt.advance(tt.glyphIndex(65)));

      var font:Font = Font.loadTrueType("tests/cherry/data/dogica.ttf", 8, 4);
      Assert.eq("size", 8, font.size);
      Assert.eq("the baseline", 7, font.base);
      Assert.eq("a line is the ascent and the descent and the gap", 10, font.lineHeight);

      var a:Glyph = font.glyph(65);
      Assert.eq("A is five pixels wide", 5, a.width);
      Assert.eq("and seven high", 7, a.height);
      Assert.eq("it sits on the baseline", 0, a.yoffset);
      Assert.eq("its advance is the em", 8, a.xadvance);
      var drawn:Array = coverage(font, a).split(",");
      Assert.isTrue("a pixel font drawn at its size has crisp pixels", int(drawn[0]) > 10);
      Assert.isTrue("and empty ones", int(drawn[1]) > 5);
      Assert.eq("the pixels are all one or the other", 35, int(drawn[0]) + int(drawn[1]));

      var space:Glyph = font.glyph(32);
      Assert.eq("a space has no pixels", 0, space.width);
      Assert.eq("but moves the pen", 8, space.xadvance);
      Assert.isNull("a missing character has no glyph", font.glyph(0x4E2D));
      Assert.eq("a line is as wide as its advances", 24, font.lineWidth("ABC"));

      var bad:ByteArray = new ByteArray();
      bad.writeUTFBytes("this is not a font at all, only text");
      Assert.throws("not a font", "Error: not a usable TrueType font", function():void { TrueType.parse(bad); });
    }
  }
}
