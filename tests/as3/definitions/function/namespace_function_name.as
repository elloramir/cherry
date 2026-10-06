/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Function/NamespaceFunctionName.as

package NamespaceFunctionName {

  public namespace testns;

  public class TestNameObj {

    function TestNameObj() {}

    testns function testNameObj():* { return "not the constructor"; }

    testns function a1 ():* { return "a1"; }
    testns function a_1 ():* { return "a_1"; }
    testns function _a1 ():* { return "_a1"; }
    testns function __a1 ():* { return "__a1"; }
    testns function _a1_ ():* { return "_a1_"; }
    testns function __a1__ ():* { return "__a1__"; }
    testns function $a1 ():* { return "$a1"; }
    testns function a$1 ():* { return "a$1"; }
    testns function a1$ ():* { return "a1$"; }
    testns function A1 ():* { return "A1"; }
    testns function cases ():* { return "cases"; }
    testns function Cases ():* { return "Cases"; }
    testns function abcdefghijklmnopqrstuvwxyz0123456789$_ ():* { return "all"; }
  }

}

package {
  import cherry.test.Assert;
  import NamespaceFunctionName.*;
  import cherry.test.Assert;

  class NamespaceFunctionNameClass {

    function NamespaceFunctionNameClass() {}

    function namespaceFunctionNameClass():* { return "not the constructor"; }

    function a1 ():* { return "a1"; }
    function a_1 ():* { return "a_1"; }
    function _a1 ():* { return "_a1"; }
    function __a1 ():* { return "__a1"; }
    function _a1_ ():* { return "_a1_"; }
    function __a1__ ():* { return "__a1__"; }
    function $a1 ():* { return "$a1"; }
    function a$1 ():* { return "a$1"; }
    function a1$ ():* { return "a1$"; }
    function A1 ():* { return "A1"; }
    function cases ():* { return "cases"; }
    function Cases ():* { return "Cases"; }
    function abcdefghijklmnopqrstuvwxyz0123456789$_ ():* { return "all"; }
  }

  public class Main {
    public function Main() {
      use namespace testns;
      var TESTOBJ:*;
      TESTOBJ = new TestNameObj();
      Assert.eq( "inside class inside package function Name a1()", "a1", TESTOBJ.a1() );
      Assert.eq( "inside class inside package function Name a_1()", "a_1", TESTOBJ.a_1() );
      Assert.eq( "inside class inside package function Name _a1()", "_a1", TESTOBJ._a1() );
      Assert.eq( "inside class inside package function Name __a1()", "__a1", TESTOBJ.__a1() );
      Assert.eq( "inside class inside package function Name _a1_()", "_a1_", TESTOBJ._a1_() );
      Assert.eq( "inside class inside package function Name __a1__()", "__a1__", TESTOBJ.__a1__() );
      Assert.eq( "inside class inside package function Name $a1()", "$a1", TESTOBJ.$a1() );
      Assert.eq( "inside class inside package function Name a$1()", "a$1", TESTOBJ.a$1() );
      Assert.eq( "inside class inside package function Name a1$()", "a1$", TESTOBJ.a1$() );
      Assert.eq( "inside class inside package function Name A1()", "A1", TESTOBJ.A1() );
      Assert.eq( "inside class inside package function Name cases()", "cases", TESTOBJ.cases() );
      Assert.eq( "inside class inside package function Name Cases()", "Cases", TESTOBJ.Cases() );
      Assert.eq( "inside class inside package function Name all()", "all", TESTOBJ.abcdefghijklmnopqrstuvwxyz0123456789$_() );
      Assert.eq( "inside class inside package function Name constructor different case", "not the constructor", TESTOBJ.testNameObj() );
      TESTOBJ = new NamespaceFunctionNameClass();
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
      Assert.eq( "inside class outside package function Name constructor different case", "not the constructor", TESTOBJ.namespaceFunctionNameClass() );
    }
  }
}
