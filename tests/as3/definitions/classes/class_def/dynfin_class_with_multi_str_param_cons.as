/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ClassDef/dynfinClassWithMultiStrParamCons.as

package testdynfinalClassWithMultiStringParamCons{

  dynamic final public  class dynfinClassWithMultiStrParamCons{
    public var x:String;

    public function dynfinClassWithMultiStrParamCons(z:String){
      x=z;
    }

    public function myString():String{

      return x;
    }
    public function myString2():String{
      var x:String="test2";
      var y:String="test3";
      var g1= new dynfinClassWithMultiStrParamCons("test2");
      var g3=new dynfinClassWithMultiStrParamCons("hello"+
        "world");

      return g3.myString();

    }

  }

}

package {
  import cherry.test.Assert;
  import testdynfinalClassWithMultiStringParamCons.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var x = "test";
      var y = "hello"+"world";
      var dynWithStrParamCons= new dynfinClassWithMultiStrParamCons(x);
      var g2=new dynfinClassWithMultiStrParamCons(x+y);
      Assert.eq("calling public Instance method for testing constructor with single string parameter","test",dynWithStrParamCons.myString());
      Assert.eq("calling public Instance method for testing constructor with concatenated string","helloworld",dynWithStrParamCons.myString2());
      Assert.eq("calling public Instance method for testing constructor with concatenated string","testhelloworld",g2.myString());
    }
  }
}
