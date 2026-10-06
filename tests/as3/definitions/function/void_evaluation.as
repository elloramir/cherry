/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Function/VoidEvaluation.as

package voidEvaluation {

  public class TestObj
  {
    public var varF:String = "not set";
    public var varG:String = "not set";

    public function f():void
    {
      varF = "hello from f";
    }

    public function g():void
    {
      varG = "hello from g";
      return f();
    }
  }

}

package {
  import cherry.test.Assert;
  import voidEvaluation.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var TESTOBJ = new TestObj();
      var result = "exception";
      try {
        TESTOBJ.g();
        result = "no exception";
      }  catch (e1) {
        result = e1.toString();
      }
      Assert.eq("Assign function that returns void", "no exception",  result);
      Assert.eq("Test for g being called", "hello from g", TESTOBJ.varG);
      Assert.eq("Test for f being called", "hello from f", TESTOBJ.varF);
    }
  }
}
