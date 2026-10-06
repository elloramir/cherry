/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Function/PublicFunctionBody.as

package PublicFunctionBody {
  public class Custom {}
}

package PublicFunctionBody {

  class TestObjInner{
    public function noReturnNoParamsInner():* { return "noReturnNoParams"; }
    public function noReturnParamsInner(s:String, b:Boolean):* { return s; }
    public function noReturnCustomParamInner(c:Custom):* { return new Custom(); }
    public function returnNoParamsInner():String { return "returnNoParams"; }
    public function returnParamsInner(s:String, b:Boolean):String { return s; }
    public function returnCustomNoParamsInner():Custom { return new Custom(); }
  }

  public class TestObj extends TestObjInner {
    public function noReturnNoParams():* { return noReturnNoParamsInner(); }
    public function noReturnParams(s:String, b:Boolean):* { return noReturnParamsInner(s,b); }
    public function noReturnCustomParam(c:Custom):* { return noReturnCustomParamInner(c); }
    public function returnNoParams():String { return returnNoParamsInner(); }
    public function returnParams(s:String, b:Boolean):String { return returnParamsInner(s,b); }
    public function returnCustomNoParams():Custom { return returnCustomNoParamsInner(); }
  }

}

package PublicFunctionBody {
  public function noReturnCustomParamInner(c:Custom):* { return new Custom(); }
  public function noReturnCustomParam(c:Custom):* { return noReturnCustomParamInner(c); }
}

package PublicFunctionBody {
  public function noReturnNoParamsInner():* { return "noReturnNoParams"; }
  public function noReturnNoParams():* { return noReturnNoParamsInner(); }
}

package PublicFunctionBody {
  public function noReturnParamsInner(s:String, b:Boolean):* { return s; }
  public function noReturnParams(s:String, b:Boolean):* { return noReturnParamsInner(s,b); }
}

package PublicFunctionBody {

  public function returnCustomNoParamsInner():Custom { return new Custom(); }
  public function returnCustomNoParams():Custom { return returnCustomNoParamsInner(); }
}

package PublicFunctionBody {
  public function returnNoParamsInner():String { return "returnNoParams"; }
  public function returnNoParams():String { return returnNoParamsInner(); }
}

package PublicFunctionBody {
  public function returnParamsInner(s:String, b:Boolean):String { return s; }
  public function returnParams(s:String, b:Boolean):String { return returnParamsInner(s,b); }
}

package {
  import cherry.test.Assert;
  import PublicFunctionBody.*;
  import cherry.test.Assert;

  class PublicFunctionBodyClass {
    public function noReturnNoParams():* { return "noReturnNoParams"; }
    public function noReturnParams(s:String, b:Boolean):* { return s; }
    public function noReturnCustomParam(c:Custom):* { return new Custom(); }
    public function returnNoParams():String { return "returnNoParams"; }
    public function returnParams(s:String, b:Boolean):String { return s; }
    public function returnCustomNoParams():Custom { return new Custom(); }
  }
  function noReturnNoParamsNoPackage():* { return "noReturnNoParams"; }
  function noReturnParamsNoPackage(s:String, b:Boolean):* { return s; }
  function noReturnCustomParamNoPackage(c:Custom):* { return new Custom(); }
  function returnNoParamsNoPackage():String { return "returnNoParams"; }
  function returnParamsNoPackage(s:String, b:Boolean):String { return s; }
  function returnCustomNoParamsNoPackage():Custom { return new Custom(); }

  var s:String;
  var b:Boolean;
  var c:Custom;

  public class Main {
    public function Main() {
      var TESTOBJ:*;
      s = new String("this is a test");
      b = new Boolean(true);
      c = new Custom();
      TESTOBJ = new TestObj();
      Assert.eq( "TESTOBJ.noReturnNoParams()", "noReturnNoParams", TESTOBJ.noReturnNoParams() );
      Assert.eq( "TESTOBJ.noReturnParams(s,b)", "this is a test", TESTOBJ.noReturnParams(s,b) );
      Assert.eq( "TESTOBJ.noReturnCustomParams()", "[object Custom]", String(TESTOBJ.noReturnCustomParam(c)) );
      Assert.eq( "TESTOBJ.returnNoParams()", "returnNoParams", TESTOBJ.returnNoParams() );
      Assert.eq( "TESTOBJ.returnParams(s,b)", "this is a test", TESTOBJ.returnParams(s,b) );
      Assert.eq( "TESTOBJ.returnCustomNoParams()", "[object Custom]", String(TESTOBJ.returnCustomNoParams()) );
      Assert.eq( "noReturnNoParams()", "noReturnNoParams", noReturnNoParams() );
      Assert.eq( "noReturnParams(s,b)", "this is a test", noReturnParams(s,b) );
      Assert.eq( "noReturnCustomParams()", "[object Custom]", String(noReturnCustomParam(c)) );
      Assert.eq( "returnNoParams()", "returnNoParams", returnNoParams() );
      Assert.eq( "returnParams(s,b)", "this is a test", returnParams(s,b) );
      Assert.eq( "returnCustomNoParams()", "[object Custom]", String(returnCustomNoParams()) );
      TESTOBJ = new PublicFunctionBodyClass();
      Assert.eq( "TESTOBJ.noReturnNoParams()", "noReturnNoParams", TESTOBJ.noReturnNoParams() );
      Assert.eq( "TESTOBJ.noReturnParams(s,b)", "this is a test", TESTOBJ.noReturnParams(s,b) );
      Assert.eq( "TESTOBJ.noReturnCustomParams()", "[object Custom]", String(TESTOBJ.noReturnCustomParam(c)) );
      Assert.eq( "TESTOBJ.returnNoParams()", "returnNoParams", TESTOBJ.returnNoParams() );
      Assert.eq( "TESTOBJ.returnParams(s,b)", "this is a test", TESTOBJ.returnParams(s,b) );
      Assert.eq( "TESTOBJ.returnCustomNoParams()", "[object Custom]", String(TESTOBJ.returnCustomNoParams()) );
      Assert.eq( "noReturnNoParamsNoPackage()", "noReturnNoParams", noReturnNoParamsNoPackage() );
      Assert.eq( "noReturnParamsNoPackage(s,b)", "this is a test", noReturnParamsNoPackage(s,b) );
      Assert.eq( "noReturnCustomParamsNoPackage()", "[object Custom]", String(noReturnCustomParamNoPackage(c)) );
      Assert.eq( "returnNoParamsNoPackage()", "returnNoParams", returnNoParamsNoPackage() );
      Assert.eq( "returnParamsNoPackage(s,b)", "this is a test", returnParamsNoPackage(s,b) );
      Assert.eq( "returnCustomNoParamsNoPackage()", "[object Custom]", String(returnCustomNoParamsNoPackage()) );
    }
  }
}
