/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Function/OverrideFunctionBody.as

package OverrideFunctionBody {
  public class Custom {}
}

package OverrideFunctionBody {

  public class TestObjBase {
    public function noReturnNoParams():* { return null; }
    public function noReturnParams(s:String, b:Boolean):* { return null; }
    public function noReturnCustomParam(c:Custom):* { return null; }
    public function returnNoParams():String { return null; }
    public function returnParams(s:String, b:Boolean):String { return null; }
    public function returnCustomNoParams():Custom { return null; }
  }

  public class TestObj extends TestObjBase {
    override public function noReturnNoParams():* { return "noReturnNoParams"; }
    override public function noReturnParams(s:String, b:Boolean):* { return s; }
    override public function noReturnCustomParam(c:Custom):* { return new Custom(); }
    override public function returnNoParams():String { return "returnNoParams"; }
    override public function returnParams(s:String, b:Boolean):String { return s; }
    override public function returnCustomNoParams():Custom { return new Custom(); }
  }

}

package {
  import cherry.test.Assert;
  import OverrideFunctionBody.*;
  import cherry.test.Assert;

  class OverrideFunctionBodyBase {
    function OverrideFunctionBodyBase() {}
    function noReturnNoParams():* { return null; }
    function noReturnParams(s:String, b:Boolean):* { return null; }
    function noReturnCustomParam(c:Custom):* { return null; }
    function returnNoParams():String { return null; }
    function returnParams(s:String, b:Boolean):String { return null; }
    function returnCustomNoParams():Custom { return null; }
  }
  class OverrideFunctionBodyClass extends OverrideFunctionBodyBase {
    function OverrideFunctionBodyClass() {}
    override function noReturnNoParams():* { return "noReturnNoParams"; }
    override function noReturnParams(s:String, b:Boolean):* { return s; }
    override function noReturnCustomParam(c:Custom):* { return new Custom(); }
    override function returnNoParams():String { return "returnNoParams"; }
    override function returnParams(s:String, b:Boolean):String { return s; }
    override function returnCustomNoParams():Custom { return new Custom(); }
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
      Assert.eq( "TESTOBJ.noReturnCustomParams(c)", "[object Custom]", String(TESTOBJ.noReturnCustomParam(c)) );
      Assert.eq( "TESTOBJ.returnNoParams()", "returnNoParams", TESTOBJ.returnNoParams() );
      Assert.eq( "TESTOBJ.returnParams(s,b)", "this is a test", TESTOBJ.returnParams(s,b) );
      Assert.eq( "TESTOBJ.returnCustomNoParams()", "[object Custom]", String(TESTOBJ.returnCustomNoParams()) );
      TESTOBJ = new OverrideFunctionBodyClass();
      Assert.eq( "TESTOBJ.noReturnNoParams()", "noReturnNoParams", TESTOBJ.noReturnNoParams() );
      Assert.eq( "TESTOBJ.noReturnParams(s,b)", "this is a test", TESTOBJ.noReturnParams(s,b) );
      Assert.eq( "TESTOBJ.noReturnCustomParams()", "[object Custom]", String(TESTOBJ.noReturnCustomParam(c)) );
      Assert.eq( "TESTOBJ.returnNoParams()", "returnNoParams", TESTOBJ.returnNoParams() );
      Assert.eq( "TESTOBJ.returnParams(s,b)", "this is a test", TESTOBJ.returnParams(s,b) );
      Assert.eq( "TESTOBJ.returnCustomNoParams()", "[object Custom]", String(TESTOBJ.returnCustomNoParams()) );
    }
  }
}
