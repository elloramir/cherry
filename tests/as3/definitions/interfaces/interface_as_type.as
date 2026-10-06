/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Interfaces/InterfaceAsType.as

package InterfaceAsType {
  interface A {
    function a():*;
  }
  interface B {
    function b():*;
  }
  interface C extends A, B {
  }

  class X implements A, B {
    public function a():* {
      return "x.A::a()";
    }
    public function b():* {
      return "x.B::b()";
    }
  }
  class Y implements C {
    public function a():* {
      return "y.A::a()";
    }
    public function b():* {
      return "y.B::b()";
    }
  }

  public class TypeTest {
    var ax : A = new X();
    var bx : B = new X();
    var x : X = new X();
    var ay : A = new Y();
    var by : B = new Y();
    var c : C = new Y();
    var y : Y = new Y();
    public function doCallXViaA() : String {
      return ax.a();
    }
    public function doCallXViaB() : String {
      return bx.b();
    }
    private function callArgA(aa:A) : String {
      return aa.a();
    }
    private function callArgB(bb:B) : String {
      return bb.b();
    }
    public function doCallXViaArgs() : String {
      return callArgA(x) + "," + callArgB(x);
    }
    private function returnXAsA() : A {
      return new X();
    }
    private function returnXAsB() : B {
      return new X();
    }
    public function doCallXViaReturn() : String {
      return returnXAsA().a() + "," + returnXAsB().b();
    }

    public function doCallYViaA() : String {
      return ay.a();
    }
    public function doCallYViaB() : String {
      return by.b();
    }
    public function doCallYViaC() : String {
      return c.a() + "," + c.b();
    }
    private function callArgC(cc:C) : String {
      return cc.a() + "," + cc.b();
    }
    public function doCallYViaArgs() : String {
      return callArgA(y) + "," + callArgB(y);
    }
    public function doCallYViaArgC() : String {
      return callArgC(y);
    }
    private function returnYAsA() : A {
      return new Y();
    }
    private function returnYAsB() : B {
      return new Y();
    }
    private function returnYAsC() : C {
      return new Y();
    }
    public function doCallYViaReturn() : String {
      return returnYAsA().a() + "," + returnYAsB().b();
    }
    public function doCallYViaReturnC() : String {
      return returnYAsC().a() + "," + returnYAsC().b();
    }
  }
}

package {
  import cherry.test.Assert;
  import InterfaceAsType.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var eg = new TypeTest();
      Assert.eq("class as interface, call via interface", "x.A::a()", eg.doCallXViaA());
      Assert.eq("class as interface, call via interface", "x.B::b()", eg.doCallXViaB());
      Assert.eq("class passed as interface, call via args", "x.A::a(),x.B::b()", eg.doCallXViaArgs());
      Assert.eq("class returned as interface, call via result", "x.A::a(),x.B::b()", eg.doCallXViaReturn());
      Assert.eq("class as extended interface, call via interface", "y.A::a()", eg.doCallYViaA());
      Assert.eq("class as extended interface, call via interface", "y.B::b()", eg.doCallYViaB());
      Assert.eq("class as extended interface, call via extended interface", "y.A::a(),y.B::b()", eg.doCallYViaC());
      Assert.eq("class passed as extended interface, call via args", "y.A::a(),y.B::b()", eg.doCallYViaArgs());
      Assert.eq("class passed as interface, call via extended args", "y.A::a(),y.B::b()", eg.doCallYViaArgC());
      Assert.eq("class returned as extended interface, call via result", "y.A::a(),y.B::b()", eg.doCallYViaReturn());
      Assert.eq("class returned as interface, call via extended result", "y.A::a(),y.B::b()", eg.doCallYViaReturnC());
    }
  }
}
