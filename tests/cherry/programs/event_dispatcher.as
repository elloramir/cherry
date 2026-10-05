package {
  public class Event { public var type:String; public function Event(type:String) { this.type = type; } }
  public class Dispatcher {
    private var handlers:Object = {};
    public function on(type:String, fn:Function):void {
      if (handlers[type] == null) { handlers[type] = []; }
      (handlers[type] as Array).push(fn);
    }
    public function fire(e:Event):void {
      var list:Array = handlers[e.type] as Array;
      if (list == null) { return; }
      for each (var fn:Function in list) { fn(e); }
    }
  }
  public class Main { public function Main() { var d:Dispatcher = new Dispatcher(); d.on("x", function(e:Event):void { trace(e.type); }); d.fire(new Event("x")); } }
}
