/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Function/StaticFunctionName.as

package StaticFunctionName {

  class TestNameObjInner {

    function TestNameObjInner() { res = "EmptyName"; }

    function testNameObjInner():* { return "not the constructor" }

    static function a1 ():* { return "a1"; }
    static function a_1 ():* { return "a_1"; }
    static function _a1 ():* { return "_a1"; }
    static function __a1 ():* { return "__a1"; }
    static function _a1_ ():* { return "_a1_"; }
    static function __a1__ ():* { return "__a1__"; }
    static function $a1 ():* { return "$a1"; }
    static function a$1 ():* { return "a$1"; }
    static function a1$ ():* { return "a1$"; }
    static function A1 ():* { return "A1"; }
    static function cases ():* { return "cases"; }
    static function Cases ():* { return "Cases"; }
    static function abcdefghijklmnopqrstuvwxyz0123456789$_ ():* { return "all"; }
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

package {
  import cherry.test.Assert;
  import StaticFunctionName.*;
  import cherry.test.Assert;
  var res:*;

  class TestNameObjNoPackage {

    function TestNameObjNoPackage() { res = "EmptyName"; }

    function testNameObjNoPackage():* { return "not the constructor" }

    static function a1 ():* { return "a1"; }
    static function a_1 ():* { return "a_1"; }
    static function _a1 ():* { return "_a1"; }
    static function __a1 ():* { return "__a1"; }
    static function _a1_ ():* { return "_a1_"; }
    static function __a1__ ():* { return "__a1__"; }
    static function $a1 ():* { return "$a1"; }
    static function a$1 ():* { return "a$1"; }
    static function a1$ ():* { return "a1$"; }
    static function A1 ():* { return "A1"; }
    static function cases ():* { return "cases"; }
    static function Cases ():* { return "Cases"; }
    static function abcdefghijklmnopqrstuvwxyz0123456789$_ ():* { return "all"; }
  }

  public class Main {
    public function Main() {
      var TESTOBJ = new TestNameObj();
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
      Assert.eq( "inside class outside package function Name a1()", "a1", TestNameObjNoPackage.a1() );
      Assert.eq( "inside class outside package function Name a_1()", "a_1", TestNameObjNoPackage.a_1() );
      Assert.eq( "inside class outside package function Name _a1()", "_a1", TestNameObjNoPackage._a1() );
      Assert.eq( "inside class outside package function Name __a1()", "__a1", TestNameObjNoPackage.__a1() );
      Assert.eq( "inside class outside package function Name _a1_()", "_a1_", TestNameObjNoPackage._a1_() );
      Assert.eq( "inside class outside package function Name __a1__()", "__a1__", TestNameObjNoPackage.__a1__() );
      Assert.eq( "inside class outside package function Name $a1()", "$a1", TestNameObjNoPackage.$a1() );
      Assert.eq( "inside class outside package function Name a$1()", "a$1", TestNameObjNoPackage.a$1() );
      Assert.eq( "inside class outside package function Name a1$()", "a1$", TestNameObjNoPackage.a1$() );
      Assert.eq( "inside class outside package function Name A1()", "A1", TestNameObjNoPackage.A1() );
      Assert.eq( "inside class outside package function Name cases()", "cases", TestNameObjNoPackage.cases() );
      Assert.eq( "inside class outside package function Name Cases()", "Cases", TestNameObjNoPackage.Cases() );
      Assert.eq( "inside class outside package function Name all()", "all", TestNameObjNoPackage.abcdefghijklmnopqrstuvwxyz0123456789$_() );
    }
  }
}
