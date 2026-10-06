/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Function/PrivateFunctionBody.as

package PrivateFunctionBody {
  public class Custom {}
}

package PrivateFunctionBody {

  public class TestObj {
    private function noReturnNoParamsInner():* { return "noReturnNoParams"; }
    private function noReturnParamsInner(s:String, b:Boolean):* { return s; }
    private function noReturnCustomParamInner(c:Custom):* { return new Custom(); }
    private function returnNoParamsInner():String { return "returnNoParams"; }
    private function returnParamsInner(s:String, b:Boolean):String { return s; }
    private function returnCustomNoParamsInner():Custom { return new Custom(); }

    public function noReturnNoParams():* { return noReturnNoParamsInner(); }
    public function noReturnParams(s:String, b:Boolean):* { return noReturnParamsInner(s,b); }
    public function noReturnCustomParam(c:Custom):* { return noReturnCustomParamInner(c); }
    public function returnNoParams():String { return returnNoParamsInner(); }
    public function returnParams(s:String, b:Boolean):String { return returnParamsInner(s,b); }
    public function returnCustomNoParams():Custom { return returnCustomNoParamsInner(); }
  }

}

package {
  import cherry.test.Assert;
  import PrivateFunctionBody.*;
  import cherry.test.Assert;

  class PrivateFunctionBodyClass{
    private function noReturnNoParamsInner():* { return "noReturnNoParams"; }
    private function noReturnParamsInner(s:String, b:Boolean):* { return s; }
    private function noReturnCustomParamInner(c:Custom):* { return new Custom(); }
    private function returnNoParamsInner():String { return "returnNoParams"; }
    private function returnParamsInner(s:String, b:Boolean):String { return s; }
    private function returnCustomNoParamsInner():Custom { return new Custom(); }

    public function noReturnNoParams():* { return noReturnNoParamsInner(); }
    public function noReturnParams(s:String, b:Boolean):* { return noReturnParamsInner(s,b); }
    public function noReturnCustomParam(c:Custom):* { return noReturnCustomParamInner(c); }
    public function returnNoParams():String { return returnNoParamsInner(); }
    public function returnParams(s:String, b:Boolean):String { return returnParamsInner(s,b); }
    public function returnCustomNoParams():Custom { return returnCustomNoParamsInner(); }
  }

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
      TESTOBJ = new PrivateFunctionBodyClass();
      Assert.eq( "TESTOBJ.noReturnNoParams()", "noReturnNoParams", TESTOBJ.noReturnNoParams() );
      Assert.eq( "TESTOBJ.noReturnParams(s,b)", "this is a test", TESTOBJ.noReturnParams(s,b) );
      Assert.eq( "TESTOBJ.noReturnCustomParams()", "[object Custom]", String(TESTOBJ.noReturnCustomParam(c)) );
      Assert.eq( "TESTOBJ.returnNoParams()", "returnNoParams", TESTOBJ.returnNoParams() );
      Assert.eq( "TESTOBJ.returnParams(s,b)", "this is a test", TESTOBJ.returnParams(s,b) );
      Assert.eq( "TESTOBJ.returnCustomNoParams()", "[object Custom]", String(TESTOBJ.returnCustomNoParams()) );
    }
  }
}
