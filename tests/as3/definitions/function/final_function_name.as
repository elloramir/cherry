/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Function/FinalFunctionName.as

package FinalFunctionName {

  class TestNameObjInner {

    function TestNameObjInner() { res = "EmptyName"; }

    final function testNameObjInner():* { return "not the constructor" }

    final function a1 ():* { return "a1"; }
    final function a_1 ():* { return "a_1"; }
    final function _a1 ():* { return "_a1"; }
    final function __a1 ():* { return "__a1"; }
    final function _a1_ ():* { return "_a1_"; }
    final function __a1__ ():* { return "__a1__"; }
    final function $a1 ():* { return "$a1"; }
    final function a$1 ():* { return "a$1"; }
    final function a1$ ():* { return "a1$"; }
    final function A1 ():* { return "A1"; }
    final function cases ():* { return "cases"; }
    final function Cases ():* { return "Cases"; }
    final function abcdefghijklmnopqrstuvwxyz0123456789$_ ():* { return "all"; }
  }

  public class TestNameObj extends TestNameObjInner {
    public function pubTestConst():* { return testNameObjInner(); }
    public function puba1 ():* { return a1(); }
    public function puba_1 ():* { return a_1(); }
    public function pub_a1 ():* { return _a1(); }
    public function pub__a1 ():* { return __a1(); }
    public function pub_a1_ ():* { return _a1_(); }
    public function pub__a1__ ():* { return __a1__(); }
    public function pub$a1 ():* { return $a1(); }
    public function puba$1 ():* { return a$1(); }
    public function puba1$ ():* { return a1$(); }
    public function pubA1 ():* { return A1(); }
    public function pubcases ():* { return cases(); }
    public function pubCases ():* { return Cases(); }
    public function puball ():* { return abcdefghijklmnopqrstuvwxyz0123456789$_(); }
  }

}

package FinalFunctionName {
  function C1 ():* { return "C1"; }
  public function pubC1 ():* { return C1(); }
}

package FinalFunctionName {
  function $a1 ():* { return "$a1"; }
  public function pub$a1 ():* { return $a1(); }
}

package FinalFunctionName {
  function __a1 ():* { return "__a1"; }
  public function pub__a1 ():* { return __a1(); }
}

package FinalFunctionName {
  function __a1__ ():* { return "__a1__"; }
  public function pub__a1__ ():* { return __a1__(); }
}

package FinalFunctionName {
  function _a1 ():* { return "_a1"; }
  public function pub_a1 ():* { return _a1(); }
}

package FinalFunctionName {
  function _a1_ ():* { return "_a1_"; }
  public function pub_a1_ ():* { return _a1_(); }
}

package FinalFunctionName {
  function a1 ():* { return "a1"; }
  public function puba1 ():* { return a1(); }
}

package FinalFunctionName {
  function a1$ ():* { return "a1$"; }
  public function puba1$ ():* { return a1$(); }
}

package FinalFunctionName {
  function a$1 ():* { return "a$1"; }
  public function puba$1 ():* { return a$1(); }
}

package FinalFunctionName {
  function a_1 ():* { return "a_1"; }
  public function puba_1 ():* { return a_1(); }
}

package FinalFunctionName {
  function cases ():* { return "cases"; }
  function Cases ():* { return "Cases"; }

  public function pubcases ():* {
    return cases();
  }
}

package {
  import cherry.test.Assert;
  import FinalFunctionName.*;
  import cherry.test.Assert;
  var res:*;

  class FinalFunctionNameClass {

    function TestNameObjNoPackage():* { res = "EmptyName"; }

    function testNameObjNoPackage():* { return "not the constructor" }

    final function a1 ():* { return "a1"; }
    final function a_1 ():* { return "a_1"; }
    final function _a1 ():* { return "_a1"; }
    final function __a1 ():* { return "__a1"; }
    final function _a1_ ():* { return "_a1_"; }
    final function __a1__ ():* { return "__a1__"; }
    final function $a1 ():* { return "$a1"; }
    final function a$1 ():* { return "a$1"; }
    final function a1$ ():* { return "a1$"; }
    final function A1 ():* { return "A1"; }
    final function cases ():* { return "cases"; }
    final function Cases ():* { return "Cases"; }
    final function abcdefghijklmnopqrstuvwxyz0123456789$_ ():* { return "all"; }
  }

  public class Main {
    public function Main() {
      var TESTOBJ:*;
      TESTOBJ = new TestNameObj();
      Assert.eq( "inside class inside package function Name a1()", "a1", TESTOBJ.puba1() );
      Assert.eq( "inside class inside package function Name a_1()", "a_1", TESTOBJ.puba_1() );
      Assert.eq( "inside class inside package function Name _a1()", "_a1", TESTOBJ.pub_a1() );
      Assert.eq( "inside class inside package function Name __a1()", "__a1", TESTOBJ.pub__a1() );
      Assert.eq( "inside class inside package function Name _a1_()", "_a1_", TESTOBJ.pub_a1_() );
      Assert.eq( "inside class inside package function Name __a1__()", "__a1__", TESTOBJ.pub__a1__() );
      Assert.eq( "inside class inside package function Name $a1()", "$a1", TESTOBJ.pub$a1() );
      Assert.eq( "inside class inside package function Name a$1()", "a$1", TESTOBJ.puba$1() );
      Assert.eq( "inside class inside package function Name a1$()", "a1$", TESTOBJ.puba1$() );
      Assert.eq( "inside class inside package function Name A1()", "A1", TESTOBJ.pubA1() );
      Assert.eq( "inside class inside package function Name cases()", "cases", TESTOBJ.pubcases() );
      Assert.eq( "inside class inside package function Name Cases()", "Cases", TESTOBJ.pubCases() );
      Assert.eq( "inside class inside package function Name all()", "all", TESTOBJ.puball() );
      Assert.eq( "inside class inside package function Name constructor different case", "not the constructor", TESTOBJ.pubTestConst() );
      TESTOBJ = new FinalFunctionNameClass();
      Assert.eq( "inside class outside package function Name a1()", "a1", TESTOBJ.a1() );
      Assert.eq( "inside class outside package function Name a_1()", "a_1", TESTOBJ.a_1() );
      Assert.eq( "inside class outside package function Name _a1()", "_a1", TESTOBJ._a1() );
      Assert.eq( "inside class outside package function Name __a1()", "__a1", TESTOBJ.__a1() );
      Assert.eq( "inside class outside package function Name _a1_()", "_a1_", TESTOBJ._a1_() );
      Assert.eq( "inside class outside package function Name __a1__()", "__a1__", TESTOBJ.__a1__() );
      Assert.eq( "inside class outside package function Name $a1()", "$a1", TESTOBJ.$a1() );
      Assert.eq( "inside class outside package function Name a$1()", "a$1", TESTOBJ.a$1() );
      Assert.eq( "inside class outside package function Name a1$()", "a1$", TESTOBJ.a1$() );
      Assert.eq( "inside class outside package function Name A1()", "A1", TESTOBJ.A1() );
      Assert.eq( "inside class outside package function Name cases()", "cases", TESTOBJ.cases() );
      Assert.eq( "inside class outside package function Name Cases()", "Cases", TESTOBJ.Cases() );
      Assert.eq( "inside class outside package function Name all()", "all", TESTOBJ.abcdefghijklmnopqrstuvwxyz0123456789$_() );
      Assert.eq( "inside class outside package function Name constructor different case", "not the constructor", TESTOBJ.testNameObjNoPackage() );
    }
  }
}
