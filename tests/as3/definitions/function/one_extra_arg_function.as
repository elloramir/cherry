/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Function/OneExtraArgFunction.as

package OneExtraArgFunction{
  public class OneExtraArgFunctionClass{

    public function returnRest(... rest):Number { return rest.length; }

  }
}

package OneExtraArgFunction {

  class TestObjInner{

    public function returnRest(... rest):Number { return rest.length; }

  }

  public class TestObj extends TestObjInner {}

}

package OneExtraArgFunction {

  public function returnRest(... rest):Number { return rest.length; }
}

package {
  import cherry.test.Assert;
  import OneExtraArgFunction.*;
  import cherry.test.Assert;

  function returnRestNoPackage(... rest):Number { return rest.length; }

  public class Main {
    public function Main() {
      var TESTOBJ = new TestObj();
      var TESTOBJ1 = new OneExtraArgFunctionClass();
      Assert.eq( "Number TESTOBJ.returnRest()", 1, TESTOBJ.returnRest(10) );
      Assert.eq( "Number returnRest()", 1, returnRest(20) );
      Assert.eq( "Number TESTOBJ1.returnRest()", 1, TESTOBJ1.returnRest(30) );
      Assert.eq( "Number returnRestNoPackage()", 1, returnRestNoPackage(40) );
      Assert.eq( "String TESTOBJ.returnRest()", 1, TESTOBJ.returnRest("Str1") );
      Assert.eq( "String returnRest()", 1, returnRest("Str2") );
      Assert.eq( "String TESTOBJ1.returnRest()", 1, TESTOBJ1.returnRest("Str3") );
      Assert.eq( "String returnRestNoPackage()", 1, returnRestNoPackage("Str4") );
      Assert.eq( "Boolean TESTOBJ.returnRest()", 1, TESTOBJ.returnRest(true) );
      Assert.eq( "Boolean returnRest()", 1, returnRest(false) );
      Assert.eq( "Boolean TESTOBJ1.returnRest()", 1, TESTOBJ1.returnRest(true) );
      Assert.eq( "Boolean returnRestNoPackage()", 1, returnRestNoPackage(false) );
      Assert.eq( "Object TESTOBJ.returnRest()", 1, TESTOBJ.returnRest(new Object()) );
      Assert.eq( "Object returnRest()", 1, returnRest(new Object()) );
      Assert.eq( "Object TESTOBJ1.returnRest()", 1, TESTOBJ1.returnRest(new Object()) );
      Assert.eq( "Object returnRestNoPackage()", 1, returnRestNoPackage(new Object()) );
      Assert.eq( "Array TESTOBJ.returnRest()", 1, TESTOBJ.returnRest([10,20,30]) );
      Assert.eq( "Array returnRest()", 1, returnRest([10,20,30]) );
      Assert.eq( "Array TESTOBJ1.returnRest()", 1, TESTOBJ1.returnRest([10,20,30]) );
      Assert.eq( "Array returnRestNoPackage()", 1, returnRestNoPackage([10,20,30]) );
    }
  }
}
