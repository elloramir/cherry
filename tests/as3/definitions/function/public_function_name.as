/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Function/PublicFunctionName.as

package PublicFunctionName {

  public class TestNameObjInner {

    function TestNameObjInner() { res = "EmptyName"; }

    function testNameObjInner():* { return "not the constructor" }

    public function a1 ():* { return "a1"; }
    public function a_1 ():* { return "a_1"; }
    public function _a1 ():* { return "_a1"; }
    public function __a1 ():* { return "__a1"; }
    public function _a1_ ():* { return "_a1_"; }
    public function __a1__ ():* { return "__a1__"; }
    public function $a1 ():* { return "$a1"; }
    public function a$1 ():* { return "a$1"; }
    public function a1$ ():* { return "a1$"; }
    public function A1 ():* { return "A1"; }
    public function cases ():* { return "cases"; }
    public function Cases ():* { return "Cases"; }
    public function abcdefghijklmnopqrstuvwxyz0123456789$_ ():* { return "all"; }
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

package PublicFunctionName {
  public function C1 ():* { return "C1"; }
  public function pubC1 ():* { return C1(); }
}

package PublicFunctionName {
  public function $a1 ():* { return "$a1"; }
  public function pub$a1 ():* { return $a1(); }
}

package PublicFunctionName {
  public function __a1 ():* { return "__a1"; }
  public function pub__a1 ():* { return __a1(); }
}

package PublicFunctionName {
  public function __a1__ ():* { return "__a1__"; }
  public function pub__a1__ ():* { return __a1__(); }
}

package PublicFunctionName {
  public function _a1 ():* { return "_a1"; }
  public function pub_a1 ():* { return _a1(); }
}

package PublicFunctionName {
  public function _a1_ ():* { return "_a1_"; }
  public function pub_a1_ ():* { return _a1_(); }
}

package PublicFunctionName {
  public function a1 ():* { return "a1"; }
  public function puba1 ():* { return a1(); }
}

package PublicFunctionName {
  public function a1$ ():* { return "a1$"; }
  public function puba1$ ():* { return a1$(); }
}

package PublicFunctionName {
  public function a$1 ():* { return "a$1"; }
  public function puba$1 ():* { return a$1(); }
}

package PublicFunctionName {
  public function a_1 ():* { return "a_1"; }
  public function puba_1 ():* { return a_1(); }
}

package PublicFunctionName {
  public function abcdefghijklmnopqrstuvwxyz0123456789$_ ():* { return "all"; }
  public function puball ():* { return abcdefghijklmnopqrstuvwxyz0123456789$_(); }
}

package PublicFunctionName {
  public function cases ():* { return "cases"; }
  public function Cases ():* { return "Cases"; }

  public function pubcases ():* { return cases(); }
  public function pubCases ():* { return Cases(); }
}

package {
  import cherry.test.Assert;
  import PublicFunctionName.*;
  import cherry.test.Assert;
  var res:*;

  class PublicFunctionNameClass {

    function PublicFunctionNameClass() { res = "EmptyName"; }

    function publicFunctionNameClass():* { return "not the constructor" }

    public function a1 ():* { return "a1"; }
    public function a_1 ():* { return "a_1"; }
    public function _a1 ():* { return "_a1"; }
    public function __a1 ():* { return "__a1"; }
    public function _a1_ ():* { return "_a1_"; }
    public function __a1__ ():* { return "__a1__"; }
    public function $a1 ():* { return "$a1"; }
    public function a$1 ():* { return "a$1"; }
    public function a1$ ():* { return "a1$"; }
    public function A1 ():* { return "A1"; }
    public function cases ():* { return "cases"; }
    public function Cases ():* { return "Cases"; }
    public function abcdefghijklmnopqrstuvwxyz0123456789$_ ():* { return "all"; }
  }
  function b1 ():* { return "b1"; }
  function b_1 ():* { return "b_1"; }
  function _b1 ():* { return "_b1"; }
  function __b1 ():* { return "__b1"; }
  function _b1_ ():* { return "_b1_"; }
  function __b1__ ():* { return "__b1__"; }
  function $b1 ():* { return "$b1"; }
  function b$1 ():* { return "b$1"; }
  function b1$ ():* { return "b1$"; }
  function B1 ():* { return "B1"; }
  function bcases ():* { return "bcases"; }
  function BCases ():* { return "BCases"; }
  function abbcdefghijklmnopqrstuvwxyz0123456789$_ ():* { return "ball"; }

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
      Assert.eq( "outside class inside package a1()", "a1", puba1() );
      Assert.eq( "outside class inside package a_1()", "a_1", puba_1() );
      Assert.eq( "outside class inside package function Name _a1()", "_a1", pub_a1() );
      Assert.eq( "outside class inside package function Name __a1()", "__a1", pub__a1() );
      Assert.eq( "outside class inside package function Name _a1_()", "_a1_", pub_a1_() );
      Assert.eq( "outside class inside package function Name __a1__()", "__a1__", pub__a1__() );
      Assert.eq( "outside class inside package function Name $a1()", "$a1", pub$a1() );
      Assert.eq( "outside class inside package function Name a$1()", "a$1", puba$1() );
      Assert.eq( "outside class inside package function Name a1$()", "a1$", puba1$() );
      Assert.eq( "outside class inside package function Name A1()", "C1", pubC1() );
      Assert.eq( "outside class inside package function Name cases()", "cases", pubcases() );
      Assert.eq( "outside class inside package function Name Cases()", "Cases", pubCases() );
      Assert.eq( "outside class inside package function Name all()", "all", puball() );
      TESTOBJ = new PublicFunctionNameClass();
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
      Assert.eq( "inside class outside package function Name constructor different case", "not the constructor", TESTOBJ.publicFunctionNameClass() );
      Assert.eq( "outside class outside package b1()", "b1", b1() );
      Assert.eq( "outside class outside package b_1()", "b_1", b_1() );
      Assert.eq( "outside class outside package function Name _b1()", "_b1", _b1() );
      Assert.eq( "outside class outside package function Name __b1()", "__b1", __b1() );
      Assert.eq( "outside class outside package function Name _b1_()", "_b1_", _b1_() );
      Assert.eq( "outside class outside package function Name __b1__()", "__b1__", __b1__() );
      Assert.eq( "outside class outside package function Name $b1()", "$b1", $b1() );
      Assert.eq( "outside class outside package function Name b$1()", "b$1", b$1() );
      Assert.eq( "outside class outside package function Name b1$()", "b1$", b1$() );
      Assert.eq( "outside class outside package function Name B1()", "B1", B1() );
      Assert.eq( "outside class outside package function Name bcases()", "bcases", bcases() );
      Assert.eq( "outside class outside package function Name BCases()", "BCases", BCases() );
      Assert.eq( "outside class outside package function Name ball()", "ball", abbcdefghijklmnopqrstuvwxyz0123456789$_() );
    }
  }
}
