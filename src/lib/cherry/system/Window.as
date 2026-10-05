package cherry.system {
  public class Window {
    public native function open(title:String = "cherry", width:int = 960, height:int = 540,
      vsync:Boolean = true, fps:Number = 0):void;
    public native function close():void;
    public native function width():int;
    public native function height():int;

    public function onInit():void {}
    public function onFrame():void {}
    public function onEvent():void {}
    public function onClose():void {}
  }
}
