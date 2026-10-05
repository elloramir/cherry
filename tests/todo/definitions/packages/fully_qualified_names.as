/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/FullyQualifiedNames.as

package OtherPackage {
  public namespace Kitty;

  public interface IClickable {
    function whoAmI():String;
  }
}

package FullyQualifiedNames {

  import OtherPackage.*;

  public class A {
    public function whoAmI():String {
      return "A";
    }

  }

  use namespace OtherPackage.Kitty;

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

  public class B implements OtherPackage.IClickable {
    public function whoAmI():String {
      return "B";
    }

  }

  public var s:String = "hello";
  var p:String = "private";
  public function publicFunc(i:int):String {
    return "You passed " + i.toString();
  }

}

package {
  import cherry.test.Assert;
  import FullyQualifiedNames.*;
  import cherry.test.Assert;

  var p:*;
  var result:*;

  public class Main {
    public function Main() {
      var a = new FullyQualifiedNames.A();
      var b = new FullyQualifiedNames.B();
      var c = new FullyQualifiedNames.C();
      Assert.eq("Function in fully qualified class", "A", a.whoAmI());
      Assert.eq("Interface with fully qualified path", "B", b.whoAmI());
      Assert.eq("Fully qualified reference to variable", "hello", FullyQualifiedNames.s);
      try {
        p = FullyQualifiedNames.p;
        result = "no exception";
      } catch(e) {
        result = "exception";
      }
      Assert.eq("Fully qualified reference to internal variable", "exception", result);
      Assert.eq("Fully qualified reference to function", "You passed 5", FullyQualifiedNames.publicFunc(5));
      Assert.eq("Namespace variable, fully qualified path", true, c.returnNSVar());
      Assert.eq("Namespace function, fully qualified path", "1,2,3", c.callNSFunc().toString());
    }
  }
}
