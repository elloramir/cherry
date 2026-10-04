package cherry.system {
  public class Keyboard {
    public static const A:int = 65;
    public static const D:int = 68;
    public static const S:int = 83;
    public static const W:int = 87;
    public static const LEFT:int = 37;
    public static const UP:int = 38;
    public static const RIGHT:int = 39;
    public static const DOWN:int = 40;
    public static const SPACE:int = 32;
    public static const ESCAPE:int = 27;
    public static const ENTER:int = 13;
    public static native function isKeyDown(code:int):Boolean;
  }
}
