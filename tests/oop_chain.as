/*
** Copyright (c) 2026 Elloramir
**
** Permission is hereby granted, free of charge, to any person obtaining a copy
** of this software and associated documentation files (the "Software"), to
** deal in the Software without restriction, including without limitation the
** rights to use, copy, modify, merge, publish, distribute, sublicense, and/or
** sell copies of the Software, and to permit persons to whom the Software is
** furnished to do so, subject to the following conditions:
**
** The above copyright notice and this permission notice shall be included in
** all copies or substantial portions of the Software.
**
** THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
** IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
** FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
** AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
** LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
** FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS
** IN THE SOFTWARE.
*/

package {
  public interface IA { function a():String; }
  public interface IB extends IA { function b():String; }
  public class Base implements IB {
    protected var tag:String;
    public static var instances:int = 0;
    public function Base(tag:String = "base") { this.tag = tag; instances++; init(); }
    protected function init():void { trace("Base.init " + tag); }
    public function a():String { return "a:" + tag; }
    public function b():String { return "b:" + name(); }
    protected function name():String { return "Base"; }
    public static function make(t:String):Base { return new Base(t); }
  }
  public class Mid extends Base {
    public function Mid(t:String) { super(t + "-mid"); }
    override protected function init():void { trace("Mid.init " + tag); }
    override protected function name():String { return "Mid>" + super.name(); }
  }
  public class Leaf extends Mid {
    private var items:Array = [];
    public function Leaf() { super("leaf"); items.push(1); }
    override public function a():String { return "L" + super.a() + items.length; }
    public function getHandler():Function { return function():String { return this.tag + "!" + a(); }; }
  }
  public class Main {
    public static function main():void {
      var l:Leaf = new Leaf();
      trace(l.a(), l.b(), Base.instances);
      var objs:Array = [new Base(), new Mid("m"), l, Base.make("made")];
      for each (var o:Base in objs) { trace(o.a() + " " + (o is IA) + " " + (o is Mid) + " " + (o as Leaf)); }
      var h:Function = l.getHandler(); trace(h());
      var ia:IA = l; trace(ia.a()); var ib:IB = IB(l); trace(ib.b());
    }
  }
}
