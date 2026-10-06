/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Function/OneOptArgFunction.as

package OneOptArgFunction {

  function returnBooleanInner(b:Boolean = true,... rest):Boolean { return b; }
  public function returnBoolean():Boolean { return returnBooleanInner(); }
}

package OneOptArgFunction {

  function returnNumberInner(n:Number = 10,... rest):Number { return n; }
  public function returnNumber():Number { return returnNumberInner(12,true); }
}

package OneOptArgFunction{
  public class OneOptArgFunctionClass{

    public function returnString(s:String = "outside package inside class",... rest):String { return s; }
    public function returnBoolean(b:Boolean = true,... rest):Boolean { return b; }
    public function returnNumber(n:Number = 10,... rest):Number { return n; }

  }
}

package OneOptArgFunction {

  function returnStringInner(s:String = "inside package outside of class",... rest):String { return s; }
  public function returnString():String { return returnStringInner(); }

}

package OneOptArgFunction {

  class TestObjInner{

    function returnStringInner(s:String = "inside class inside package",... rest):String { return s; }
    function returnBooleanInner(b:Boolean = true,... rest):Boolean { return b; }
    function returnNumberInner(n:Number = 10,... rest):Number { return n; }
  }

  public class TestObj extends TestObjInner {

    public function returnString():String { return returnStringInner(); }
    public function returnBoolean():Boolean { return returnBooleanInner(); }
    public function returnNumber():Number { return returnNumberInner(); }
  }

}

package {
  import cherry.test.Assert;
  import OneOptArgFunction.*;
  import cherry.test.Assert;

  function returnStringNoPackage(s:String = "outside package and outside class",... rest):String { return s; }
  function returnBooleanNoPackage(b:Boolean = true,... rest):Boolean { return b; }
  function returnNumberNoPackage(n:Number = 10,... rest):Number { return n; }

  var s:String;
  var b:Boolean;

  public class Main {
    public function Main() {
      var TESTOBJ = new TestObj();
      var TESTOBJ1 = new OneOptArgFunctionClass();
      s = new String("this is a test");
      b = new Boolean(true);
      Assert.eq( "TESTOBJ.returnString()", "inside class inside package", TESTOBJ.returnString() );
      Assert.eq( "returnString()", "inside package outside of class", returnString() );
      Assert.eq( "TESTOBJ1.returnString()", "outside package inside class", TESTOBJ1.returnString() );
      Assert.eq( "returnStringNoPackage()", "outside package and outside class", returnStringNoPackage("outside package and outside class",true) );
      Assert.eq( "TESTOBJ.returnBoolean()", true, TESTOBJ.returnBoolean() );
      Assert.eq( "returnBoolean()", true, returnBoolean() );
      Assert.eq( "TESTOBJ1.returnBoolean()", true, TESTOBJ1.returnBoolean() );
      Assert.eq( "returnBooleanNoPackage()", true, returnBooleanNoPackage() );
      Assert.eq( "TESTOBJ.returnNumber()", 10, TESTOBJ.returnNumber() );
      Assert.eq( "returnNumber()", 12, returnNumber() );
      Assert.eq( "TESTOBJ1.returnNumber()", 9, TESTOBJ1.returnNumber(9,10) );
      Assert.eq( "returnNumberNoPackage()", 11, returnNumberNoPackage(11,"Hello") );
    }
  }
}
