/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Function/MultipleExtraArgFunction3.as

package MultipleExtraArgFunction3 {

  public interface Inter {
    function returnRest(obj:Object,arr:Array,... rest):Number;
  }
}

package MultipleExtraArgFunction3{
  public class MultipleExtraArgFunction3Class implements Inter {

    public function returnRest(obj:Object,arr:Array,... rest):Number {

      var count = rest.length;
      var a:int = 0;

      return count;

    }

  }
}

package MultipleExtraArgFunction3 {

  class TestObjInner implements Inter{

    public function returnRest(obj:Object, arr:Array, ... rest):Number {

      var count = rest.length;

      var a:int = 0;

      return count;

    }

  }

  public class TestObj extends TestObjInner {}
}

package MultipleExtraArgFunction3 {

  public function returnRest(str:String,arr:Array,... rest):Number {

    var count = rest.length;

    var a:int = 0;

    return count;

  }
}

package {
  import cherry.test.Assert;
  import MultipleExtraArgFunction3.*;
  import cherry.test.Assert;

  function returnRestNoPackage(str:String,n:Number,obj:Object,... rest):Number {
    var count = rest.length;
    var a:int = 0;
    return count;
  }

  public class Main {
    public function Main() {
      var TESTOBJ = new TestObj();
      var TESTOBJ1 = new MultipleExtraArgFunction3Class();
      Assert.eq( "TESTOBJ.returnRest()", 6, TESTOBJ.returnRest(new Object(), [20,30],40,10,false,"hello", [123],[345]) );
      Assert.eq( "returnRest()", 7, returnRest("Str",[1,2,3],[10,11,12],false,"hello",new Object(), [123],[345],"hello") );
      Assert.eq( "TESTOBJ1.returnRest()", 6, TESTOBJ1.returnRest(new Object(),[1,2,3],10,new Object(),"hello",new Object(), [123],[345]) );
      Assert.eq( "returnRestNoPackage()", 6, returnRestNoPackage("Str",1000,new Object(),10,"str2","hello",new Object(), [123],[345]) );
    }
  }
}
