/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/MultiplePackageDef.as

package thisisthefirstempytpackagedefinition {}

package thisisthesecondempytpackagedefintition{}

package testimportpackagesub{
  public var ti = 'PASSED';
}

package testimportpackage{
  import testimportpackagesub.*;
  public var testimport = ti;
}

package testfunctiondefinition{
  public function testfunction():* {return 'this is a function in the package';}
}

package testinterfacedefinition{
  public interface blah {
    function testinterfacefunc():*;
  }
  public class testinterface {
    public function testinterfacefunc():* { return "this is an interface definition";}
  }
}

package testclassdefinition{
  public class testclass{
    public function testclassfunc():* { return 'this is a class definition';}
  }
}

package testnamespacedefinition{
  public class myClass {
    public namespace testnamespace;
    use namespace testnamespace;
    testnamespace var macaroni = "cheese";
    public function getCheese():* {
      return testnamespace::macaroni;
    }
  }
}

package foo{
  public var a = 'PASSED';
}

package bar{
  public var b = 'PASSED';
}

package {
  import cherry.test.Assert;
  import testimportpackage.*;
  import testfunctiondefinition.*;
  import testinterfacedefinition.*;
  import testclassdefinition.*;
  import testnamespacedefinition.*;
  import foo.*;
  import bar.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var abc = new testclass();
      var def = new testinterface();
      var c = new myClass();
      Assert.eq( "multiple package definitions import", "PASSED", testimport );
      Assert.eq( "multiple package definitions function", "this is a function in the package", testfunction() );
      Assert.eq( "multiple package definitions interface", "this is an interface definition", def.testinterfacefunc() );
      Assert.eq( "multiple package definitions class", "this is a class definition", abc.testclassfunc());
      Assert.eq( "multiple package definitions variable 1", "PASSED", a );
      Assert.eq( "multiple package definitions variable 2", "PASSED", b );
      Assert.eq( "multiple package definitions ns variable", "cheese", c.getCheese());
    }
  }
}
