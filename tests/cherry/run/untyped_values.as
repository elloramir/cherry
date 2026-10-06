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

package Zoo {
  public namespace wild;

  public class Cat {
    public function speak():String { return "meow"; }
    public function feed(food:String, times:int = 1):String { return food + times; }
    wild function roar():String { return "cat roar"; }
    var hidden:int = 3;
  }

  public class Dog {
    public function speak(loud:Boolean = false):String { return loud ? "WOOF" : "woof"; }
    public function feed(times:int):int { return times * 2; }
    wild function roar():String { return "dog roar"; }
  }

  public class Box {
    private var secret:int = 1;
    public static function make():String { return "made"; }
  }
}

package {
  import cherry.test.Assert;
  import Zoo.*;

  public class Main {
    public function Main() {
      undefinedAndNull();
      arithmetic();
      methodsByName();
      visibility();
      functionValues();
      caught();
    }

    private function undefinedAndNull():void {
      var u:* = undefined;
      var n:* = null;
      var never:*;
      var s:String = null;
      var viaString:* = s;
      Assert.eq("undefined is not null", false, u === n);
      Assert.eq("undefined equals null", true, u == n);
      Assert.eq("an unassigned * is undefined", true, never === undefined);
      Assert.eq("a null String is null", true, viaString === null);
      Assert.eq("typeof undefined", "undefined", typeof u);
      Assert.eq("typeof null", "object", typeof n);
      Assert.eq("void 0", "undefined", typeof void 0);
      Assert.eq("String(undefined)", "undefined", String(u));
      Assert.eq("String(null)", "null", String(n));
      Assert.eq("undefined as a number", true, isNaN(Number(u)));
      Assert.eq("null as a number", 0, Number(n));
      var num:Number = u;
      Assert.eq("a Number cannot hold undefined", true, isNaN(num));
      var text:String = u;
      Assert.eq("a String cannot hold undefined", null, text);
      var o:Object = null;
      var viaObject:* = o;
      Assert.eq("a null object is null", true, viaObject === null);
      var arr:Array = [1];
      Assert.eq("past the end of an array", true, arr[3] === undefined);
      var bag:* = {};
      Assert.eq("a property that is not there", true, bag.nothing === undefined);
    }

    private function arithmetic():void {
      var t:* = 0;
      t += 4;
      t *= 3;
      t -= 2;
      Assert.eq("compound operators on *", 10, t);
      var s:* = "a";
      s += "b";
      s += 1;
      Assert.eq("+= text", "ab1", s);
      Assert.eq("* + number", "a1", s.charAt(0) + 1);
      var a:* = 5;
      var b:* = "5";
      Assert.eq("number + text", "55", a + b);
      Assert.eq("number + number", 10, a + a);
      var i:* = 0;
      while (i < 3) { i++; }
      Assert.eq("++ on *", 3, i);
      Assert.eq("x++ is a number", "number", typeof i++);
    }

    private function methodsByName():void {
      var pets:Array = [new Cat(), new Dog()];
      var cat:* = pets[0];
      var dog:* = pets[1];
      Assert.eq("same name, other class", "meow", cat.speak());
      Assert.eq("same name, other signature", "woof", dog.speak());
      Assert.eq("same name, with an argument", "WOOF", dog.speak(true));
      Assert.eq("fewer parameters", "cake1", cat.feed("cake"));
      Assert.eq("other parameters", 8, dog.feed(4));
      var guards:int = 0;
      try { dog.feed(); } catch (e:ArgumentError) { guards++; }
      Assert.eq("too few arguments", 1, guards);
      use namespace wild;
      Assert.eq("a name of an open namespace", "cat roar", cat.roar());
      Assert.eq("a name of an open namespace in another class", "dog roar", dog.roar());
    }

    private function visibility():void {
      var cat:* = new Cat();
      var box:* = new Box();
      var caught:Array = [];
      try { trace(cat.hidden); } catch (e:ReferenceError) { caught.push(e.errorID); }
      try { trace(box.secret); } catch (e:ReferenceError) { caught.push(e.errorID); }
      try { cat.hidden = 4; } catch (e:ReferenceError) { caught.push(e.errorID); }
      Assert.eq("members that are not visible", "1069,1069,1056", caught.join(","));
    }

    private function functionValues():void {
      var f:Function = Box.make;
      Assert.eq("a static method as a value", "made", f());
      Assert.eq("one function, one value", true, Box.make === Box.make);
      var g:* = f;
      Assert.eq("typeof function", "function", typeof g);
      var calls:int = 0;
      try { var five:* = 5; five(); } catch (e:TypeError) { calls++; }
      try { var none:* = null; none.go(); } catch (e:TypeError) { calls++; }
      Assert.eq("calling what is not a function", 2, calls);
    }

    private function caught():void {
      var message:String = "";
      try { throw new RangeError("out"); } catch (e) { message = e.message + "/" + e.name + "/" + (e is RangeError); }
      Assert.eq("a caught value of any type", "out/RangeError/true", message);
      try { throw 7; } catch (e) { message = String(e + 1); }
      Assert.eq("a caught number", "8", message);
    }
  }
}
