package cherry.system {
  public class Window {
    public static native function open(title:String, w:int, h:int):void;
    public static native function close():void;
    public static native function width():int;
    public static native function height():int;
    public static native function shouldClose():Boolean;
  }
}
