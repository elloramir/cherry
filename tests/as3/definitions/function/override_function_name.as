/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Function/OverrideFunctionName.as

package OverrideFunctionName {

  public class TestNameObjBase {

    public function TestNameObjBase() {}

    public function testNameObj():* { return null; }

    public function a1 ():* { return null; }
    public function a_1 ():* { return null; }
    public function _a1 ():* { return null; }
    public function __a1 ():* { return null; }
    public function _a1_ ():* { return null; }
    public function __a1__ ():* { return null; }
    public function $a1 ():* { return null; }
    public function a$1 ():* { return null; }
    public function a1$ ():* { return null; }
    public function A1 ():* { return null; }
    public function cases ():* { return null; }
    public function Cases ():* { return null; }
    public function abcdefghijklmnopqrstuvwxyz0123456789$_ ():* { return null; }
  }

  public class TestNameObj extends TestNameObjBase {

    public function TestNameObj() {}

    override public function testNameObj():* { return "not the constructor" }

    override public function a1 ():* { return "a1"; }
    override public function a_1 ():* { return "a_1"; }
    override public function _a1 ():* { return "_a1"; }
    override public function __a1 ():* { return "__a1"; }
    override public function _a1_ ():* { return "_a1_"; }
    override public function __a1__ ():* { return "__a1__"; }
    override public function $a1 ():* { return "$a1"; }
    override public function a$1 ():* { return "a$1"; }
    override public function a1$ ():* { return "a1$"; }
    override public function A1 ():* { return "A1"; }
    override public function cases ():* { return "cases"; }
    override public function Cases ():* { return "Cases"; }
    override public function abcdefghijklmnopqrstuvwxyz0123456789$_ ():* { return "all"; }
  }

}

package {
  import cherry.test.Assert;
  import OverrideFunctionName.*;
  import cherry.test.Assert;

  class OverrideFunctionNameClassBase {

    function OverrideFunctionNameClassBase() {}

    function overrideFunctionNameClass():* { return null; }

    function a1 ():* { return null; }
    function a_1 ():* { return null; }
    function _a1 ():* { return null; }
    function __a1 ():* { return null; }
    function _a1_ ():* { return null; }
    function __a1__ ():* { return null; }
    function $a1 ():* { return null; }
    function a$1 ():* { return null; }
    function a1$ ():* { return null; }
    function A1 ():* { return null; }
    function cases ():* { return null; }
    function Cases ():* { return null; }
    function abcdefghijklmnopqrstuvwxyz0123456789$_ ():* { return null; }
  }
  class OverrideFunctionNameClass extends OverrideFunctionNameClassBase {

    function OverrideFunctionNameClass() {}

    override function overrideFunctionNameClass():* { return "not the constructor" }

    override function a1 ():* { return "a1"; }
    override function a_1 ():* { return "a_1"; }
    override function _a1 ():* { return "_a1"; }
    override function __a1 ():* { return "__a1"; }
    override function _a1_ ():* { return "_a1_"; }
    override function __a1__ ():* { return "__a1__"; }
    override function $a1 ():* { return "$a1"; }
    override function a$1 ():* { return "a$1"; }
    override function a1$ ():* { return "a1$"; }
    override function A1 ():* { return "A1"; }
    override function cases ():* { return "cases"; }
    override function Cases ():* { return "Cases"; }
    override function abcdefghijklmnopqrstuvwxyz0123456789$_ ():* { return "all"; }
  }

  public class Main {
    public function Main() {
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
      TESTOBJ = new OverrideFunctionNameClass();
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
      Assert.eq( "inside class outside package function Name constructor different case", "not the constructor", TESTOBJ.overrideFunctionNameClass() );
    }
  }
}
