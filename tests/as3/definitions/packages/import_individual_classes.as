/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/ImportIndividualClasses.as

package ImportIndividualClasses {

  public interface IClickable {
    function whoAmI():String;
  }
}

package ImportIndividualClasses {

  public class A {
    public function whoAmI():String {
      return "A";
    }

  }
}

package ImportIndividualClasses {
  import kitty.Kitty;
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
}

package AnotherPackage {
  import ImportIndividualClasses.IClickable;
  public class B implements IClickable {
    public function whoAmI():String {
      return "B";
    }

  }

}

package ImportIndividualClasses {

  public var s:String = "hello";
  public function publicFunc(i:int):String {
    return "You passed " + i.toString();
  }
}

package kitty {
  public namespace Kitty;
}

package {
  import cherry.test.Assert;
  import ImportIndividualClasses.A;
  import AnotherPackage.B;
  import ImportIndividualClasses.C;
  import kitty.Kitty;
  import ImportIndividualClasses.s;
  import ImportIndividualClasses.publicFunc;
  import cherry.test.Assert;

  class X{
    Kitty var num:Number = 5;
    Kitty function kittyFunc(s:String):String {
      return "You said hi";
    }
  }

  public class Main {
    public function Main() {
      var a = new A();
      var b = new B();
      var c = new C();
      Assert.eq("Class A imported individually", "A", a.whoAmI());
      Assert.eq("Interface imported individually", "B", b.whoAmI());
      Assert.eq("Variable s imported individually", "hello", s);
      Assert.eq("Function publicFunc imported individually", "You passed 5", publicFunc(5));
      Assert.eq("Namespace imported individually, function", true, c.returnNSVar());
      Assert.eq("Namespace in class, imported individually,", "1,2,3", c.callNSFunc().toString());
      var obj:X = new X();
      Assert.eq("Variable, namespace imported individually", 5, obj.Kitty::num);
      Assert.eq("Function, namespace imported individually", "You said hi", obj.Kitty::kittyFunc("hi"));
    }
  }
}
