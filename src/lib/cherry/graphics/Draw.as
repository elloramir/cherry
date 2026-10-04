package cherry.graphics {
  import cherry.gpu.GPU;

  public class Draw {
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

    public static function rect(x:Number, y:Number, w:Number, h:Number):void {
      GPU.begin(GPU.QUADS);
      GPU.vertex2f(x, y);
      GPU.vertex2f(x + w, y);
      GPU.vertex2f(x + w, y + h);
      GPU.vertex2f(x, y + h);
      GPU.end();
    }

    public static function rectLines(x:Number, y:Number, w:Number, h:Number):void {
      GPU.begin(GPU.LINES);
      GPU.vertex2f(x, y); GPU.vertex2f(x + w, y);
      GPU.vertex2f(x + w, y); GPU.vertex2f(x + w, y + h);
      GPU.vertex2f(x + w, y + h); GPU.vertex2f(x, y + h);
      GPU.vertex2f(x, y + h); GPU.vertex2f(x, y);
      GPU.end();
    }

    public static function line(x1:Number, y1:Number, x2:Number, y2:Number):void {
      GPU.begin(GPU.LINES);
      GPU.vertex2f(x1, y1);
      GPU.vertex2f(x2, y2);
      GPU.end();
    }

    public static function triangle(x1:Number, y1:Number, x2:Number, y2:Number, x3:Number, y3:Number):void {
      GPU.begin(GPU.TRIANGLES);
      GPU.vertex2f(x1, y1);
      GPU.vertex2f(x2, y2);
      GPU.vertex2f(x3, y3);
      GPU.end();
    }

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
  }
}
