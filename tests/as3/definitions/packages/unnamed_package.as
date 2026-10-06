/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/UnnamedPackage.as

package {
  public var s:String = "hello";
  public function publicFunc(i:int):String {
    return "You passed " + i.toString();
  }

  public namespace Kitty;

  public interface IClickable {
    function whoAmI():String;
  }

  public class A {
    public function whoAmI():String {
      return "A";
    }
  }

  public class B implements IClickable {
    public function whoAmI():String {
      return "B";
    }
  }

  use namespace Kitty;

  public class C {
    Kitty var b:Boolean = true;
    public function returnNSVar():Boolean {
      return Kitty::b;
    }

    Kitty function returnArray():Array {
      return [1,2,3];
    }

    public function callNSFunc():* {
      var k:Array = Kitty::returnArray();
      return k;
    }
  }

  public class X{
    Kitty var num:Number = 5;
    Kitty function kittyFunc(s:String):String {
      return "You said hi";
    }
  }
}

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var a = new A();
      var b = new B();
      var c = new C();
      Assert.eq("Function defined in unNamedPackage", "A", a.whoAmI());
      Assert.eq("Interface defined in unNamedPackage", "B", b.whoAmI());
      Assert.eq("Variable defined in unNamedPackage", "hello", s);
      Assert.eq("Function defined in unNamedPackage", "You passed 5", publicFunc(5));
      Assert.eq("Namespace variable defined in unNamedPackage", true, c.returnNSVar());
      Assert.eq("Namespace function defined in unNamedPackage", "1,2,3", c.callNSFunc().toString());
      var obj:X = new X();
      Assert.eq("Variable, namespace defined in unNamedPackage", 5, obj.Kitty::num);
      Assert.eq("Function, namespace defined in unNamedPackage", "You said hi", obj.Kitty::kittyFunc("hi"));
    }
  }
}
