package cherry.graphics {
  import cherry.gpu.GPU;

  public class Draw {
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
