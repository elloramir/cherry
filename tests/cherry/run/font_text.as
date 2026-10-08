package {
  import cherry.graphics.font.Font;
  import cherry.graphics.font.Glyph;
  import cherry.graphics.font.Text;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var mini:Font = Font.load("tests/cherry/data/mini.fnt");
      Assert.eq("size comes from info", 8, mini.size);
      Assert.eq("line height", 10, mini.lineHeight);
      Assert.eq("base", 8, mini.base);
      Assert.eq("page image", 16, mini.image.width);
      var a:Glyph = mini.glyph(65);
      Assert.eq("glyph width", 6, a.width);
      Assert.eq("glyph yoffset", 1, a.yoffset);
      Assert.isNull("no glyph", mini.glyph(67));
      Assert.eq("kerning pair", -2, mini.kerning(65, 66));
      Assert.eq("no kerning", 0, mini.kerning(66, 65));
      Assert.eq("width with kerning", 11, mini.lineWidth("AB"));
      Assert.eq("unknown characters add nothing", 7, mini.lineWidth("AC"));
      Assert.eq("widest line", 21, mini.measure("AB\nAAA"));
      Assert.eq("measure scales", 42, mini.measure("AB\nAAA", 2));

      var t:Text = new Text(mini, "AAA AAA AAA", 25);
      Assert.eq("wraps between words", 3, t.lineCount);
      Assert.eq("first line", "AAA", t.line(0));
      Assert.eq("height", 30, t.height);
      Assert.eq("box width is the wrap width", 25, t.width);
      t.align = Text.RIGHT;
      Assert.eq("right aligned", 4, t.lineOffset(0));
      t.align = Text.CENTER;
      Assert.eq("centered", 2, t.lineOffset(0));
      t.wrap = 0;
      Assert.eq("no wrapping", 1, t.lineCount);

      var long:Text = new Text(mini, "AAAAAAAAAA", 15);
      Assert.eq("a long word is broken", 5, long.lineCount);
      Assert.eq("each piece fits", "AA", long.line(0));

      var std:Font = Font.standard();
      Assert.eq("standard font size", 20, std.size);
      Assert.isTrue("has Latin-1", std.glyph(231) != null);
      var plain:Number = std.lineWidth("acao");
      var accents:Number = std.lineWidth("ação");
      Assert.eq("an accented letter advances like its base letter", plain, accents);
      Assert.eq("accented text is the same as the characters", std.lineWidth("ç"), std.lineWidth("ç"));
    }
  }
}
