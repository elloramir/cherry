/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Function/NoExtraArgFunction.as

package NoExtraArgFunction {

  public class NoExtraArgFunctionClass{

    public function returnRest(... rest):Number { return rest.length; }

  }
}

package NoExtraArgFunction {

  class TestObjInner{

    public function returnRest(... rest):Number { return rest.length; }

  }

  public class TestObj extends TestObjInner {}

}

package NoExtraArgFunction {

  public function returnRest(... rest):Number { return rest.length; }
}

package {
  import cherry.test.Assert;
  import NoExtraArgFunction.*;
  import cherry.test.Assert;

  function returnRestNoPackage(... rest):Number { return rest.length; }

  public class Main {
    public function Main() {
      var TESTOBJ = new TestObj();
      var TESTOBJ1 = new NoExtraArgFunctionClass();
      Assert.eq( "TESTOBJ.returnRest()", 0, TESTOBJ.returnRest() );
      Assert.eq( "returnRest()", 0, returnRest() );
      Assert.eq( "TESTOBJ1.returnRest()", 0, TESTOBJ1.returnRest() );
      Assert.eq( "returnRestNoPackage()", 0, returnRestNoPackage() );
    }
  }
}
