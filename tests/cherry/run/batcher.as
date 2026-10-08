package {
  import cherry.graphics.Batcher;
  import cherry.graphics.Color;
  import cherry.graphics.OpenGL;
  import cherry.graphics.Shader;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var b:Batcher = new Batcher();

      b.rect(0, 0, 10, 10);
      b.rect(20, 0, 10, 10);
      Assert.eq("two rectangles are one batch", 1, b.batchCount);
      Assert.eq("a rectangle is four vertices", 8, b.vertexCount);
      Assert.eq("and two triangles", 12, b.indexCount);

      b.translate(5, 5);
      b.rotate(1);
      b.rect(0, 0, 10, 10);
      Assert.eq("a transform does not cut the batch", 1, b.batchCount);

      b.pushBlend(Batcher.BLEND_ADD);
      b.rect(0, 0, 10, 10);
      Assert.eq("another blend mode is another batch", 2, b.batchCount);
      b.popBlend();
      b.rect(0, 0, 10, 10);
      Assert.eq("and back again is a third", 3, b.batchCount);

      b.pushScissor(0, 0, 50, 50);
      b.rect(0, 0, 10, 10);
      b.rect(0, 0, 10, 10);
      Assert.eq("a scissor is a new batch for what it holds", 4, b.batchCount);
      b.popScissor();

      var shader:Shader = new Shader("vertex", "fragment");
      b.pushShader(shader);
      b.rect(0, 0, 10, 10);
      Assert.eq("a shader is a new batch", 5, b.batchCount);
      b.rect(0, 0, 10, 10);
      Assert.eq("the same shader joins it", 5, b.batchCount);
      b.pushShader(new Shader("vertex", "fragment"));
      b.rect(0, 0, 10, 10);
      Assert.eq("another shader is another batch", 6, b.batchCount);
      b.popShader();
      b.rect(0, 0, 10, 10);
      Assert.eq("and back to the first one is a seventh", 7, b.batchCount);
      b.popShader();
      b.rect(0, 0, 10, 10);
      Assert.eq("and the standard shader an eighth", 8, b.batchCount);

      b.beginFrame();
      Assert.eq("clear forgets the vertices", 0, b.vertexCount);
      Assert.eq("the indices", 0, b.indexCount);
      Assert.eq("and the batches", 0, b.batchCount);

      b.circle(0, 0, 10, 16);
      Assert.eq("a circle is a fan: the center and the rim", 17, b.vertexCount);
      Assert.eq("of a triangle for each segment", 48, b.indexCount);
      b.line(0, 0, 10, 10);
      Assert.eq("a thin line is its own batch", 2, b.batchCount);
      b.lineWidth = 4;
      b.line(0, 0, 10, 10);
      Assert.eq("a thick one is a quad, which joins triangles", 3, b.batchCount);
      b.rect(0, 0, 4, 4);
      Assert.eq("and the next shape too", 3, b.batchCount);

      b.beginFrame();
      b.gradientRect(0, 0, 10, 10, new Color(1, 0, 0), new Color(0, 1, 0), new Color(0, 0, 1), new Color(1, 1, 1));
      b.gradientTriangle(0, 0, 5, 0, 0, 5, new Color(1, 0, 0), new Color(0, 1, 0), new Color(0, 0, 1));
      b.quad(0, 0, 1, 0, 1, 1, 0, 1);
      Assert.eq("colored corners cost nothing more", 11, b.vertexCount);
      Assert.eq("and are one batch", 1, b.batchCount);

      Assert.throws("pop without push", "Error: pop without push", function():void { new Batcher().pop(); });
    }
  }
}
