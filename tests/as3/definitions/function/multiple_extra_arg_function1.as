/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Function/MultipleExtraArgFunction1.as

package MultipleExtraArgFunction1 {

  public class MultipleExtraArgFunction1Class{

    public function returnRest(... rest):Number { return rest.length; }

  }
}

package MultipleExtraArgFunction1 {

  class TestObjInner{

    public function returnRest(... rest):Number { return rest.length; }

  }

  public class TestObj extends TestObjInner {}

}

package MultipleExtraArgFunction1 {

  public function returnRest(... rest):Number { return rest.length; }

}

package {
  import cherry.test.Assert;
  import MultipleExtraArgFunction1.*;
  import cherry.test.Assert;

  function returnRestNoPackage(... rest):Number { return rest.length; }

  public class Main {
    public function Main() {
      var TESTOBJ = new TestObj();
      var TESTOBJ1 = new MultipleExtraArgFunction1Class();
      Assert.eq( "TESTOBJ.returnRest()", 6, TESTOBJ.returnRest(10,false,"hello",new Object(), [123],[345]) );
      Assert.eq( "returnRest()", 7, returnRest([10,11,12],false,"hello",new Object(), [123],[345],"hello") );
      Assert.eq( "TESTOBJ1.returnRest()", 6, TESTOBJ1.returnRest(10,new Object(),"hello",new Object(), [123],[345]) );
      Assert.eq( "returnRestNoPackage()", 6, returnRestNoPackage(10,"str2","hello",new Object(), [123],[345]) );
    }
  }
}
