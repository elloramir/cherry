package cherry.gpu {
  public class GPU {
    public static const POINTS:int = 0;
    public static const LINES:int = 1;
    public static const TRIANGLES:int = 2;
    public static const QUADS:int = 3;

    public static const MODELVIEW:int = 0;
    public static const PROJECTION:int = 1;
    public static const TEXTURE_MATRIX:int = 2;

    public static native function begin(mode:int):void;
    public static native function end():void;
    public static native function vertex2f(x:Number, y:Number):void;
    public static native function vertex3f(x:Number, y:Number, z:Number):void;
    public static native function color3f(r:Number, g:Number, b:Number):void;
    public static native function color4f(r:Number, g:Number, b:Number, a:Number):void;
    public static native function color4ub(r:int, g:int, b:int, a:int):void;
    public static native function texCoord2f(x:Number, y:Number):void;
    public static native function normal3f(x:Number, y:Number, z:Number):void;

    public static native function matrixMode(mode:int):void;
    public static native function loadIdentity():void;
    public static native function pushMatrix():void;
    public static native function popMatrix():void;
    public static native function translatef(x:Number, y:Number, z:Number):void;
    public static native function rotatef(angle:Number, x:Number, y:Number, z:Number):void;
    public static native function scalef(x:Number, y:Number, z:Number):void;
    public static native function ortho(left:Number, right:Number, bottom:Number, top:Number, near:Number, far:Number):void;
    public static native function perspective(fovY:Number, aspect:Number, near:Number, far:Number):void;
    public static native function frustum(left:Number, right:Number, bottom:Number, top:Number, near:Number, far:Number):void;
    public static native function viewport(x:int, y:int, w:int, h:int):void;
    public static native function scissor(x:int, y:int, w:int, h:int):void;

    public static native function setTexture(id:int):void;
    public static native function disableTexture():void;
    public static native function loadTexture(ptr:int, width:int, height:int):int;
    public static native function updateTexture(id:int, ptr:int, width:int, height:int):void;
    public static native function unloadTexture(id:int):void;
    public static native function enableDepthTest():void;
    public static native function disableDepthTest():void;
    public static native function setBlendMode(mode:int):void;
    public static native function clearColor(r:Number, g:Number, b:Number, a:Number):void;
    public static native function clear():void;
    public static native function draw():void;

    public static function drawQuad():void {
      begin(QUADS);
      texCoord2f(0, 0); vertex2f(0, 0);
      texCoord2f(1, 0); vertex2f(1, 0);
      texCoord2f(1, 1); vertex2f(1, 1);
      texCoord2f(0, 1); vertex2f(0, 1);
      end();
    }

    public static function drawCube():void {
      var s:Number = 0.5;
      begin(QUADS);
      normal3f(0, 0, 1);
      vertex3f(-s, -s, s); vertex3f(s, -s, s); vertex3f(s, s, s); vertex3f(-s, s, s);
      normal3f(0, 0, -1);
      vertex3f(-s, s, -s); vertex3f(s, s, -s); vertex3f(s, -s, -s); vertex3f(-s, -s, -s);
      normal3f(-1, 0, 0);
      vertex3f(-s, -s, -s); vertex3f(-s, -s, s); vertex3f(-s, s, s); vertex3f(-s, s, -s);
      normal3f(1, 0, 0);
      vertex3f(s, -s, s); vertex3f(s, -s, -s); vertex3f(s, s, -s); vertex3f(s, s, s);
      normal3f(0, 1, 0);
      vertex3f(-s, s, s); vertex3f(s, s, s); vertex3f(s, s, -s); vertex3f(-s, s, -s);
      normal3f(0, -1, 0);
      vertex3f(-s, -s, -s); vertex3f(s, -s, -s); vertex3f(s, -s, s); vertex3f(-s, -s, s);
      end();
    }
  }
}
