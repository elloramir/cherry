/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ClassDef/testdynfinpublicClassInitializers.as

package testdynfinpublicClassInitializer{

  dynamic final public class testdynfinpublicClassInitializers{

    public static var j:Number=1;
    public static var k:Number=0;
    public static var l:Number=0;
    public static var m:Number=0;
    for (j=1;j<2;j++)
    {
      k=j;
    }
    if(j>10){
      l=11;
    }
    else
    {
      l=j;
    }

    public static var n:Number=10;
    public static var y:Number=5;
    public static var z:Number=k/y;

    do{
      m=m+1
    }while(m<2);
  }
  public class testdyfinpublicClassInitializersWrap{
    public function MyNumber1():Number{
      return testdynfinpublicClassInitializers.k;
    }
    public function MyNumber2():Number{
      return testdynfinpublicClassInitializers.l;
    }
    public function MyNumber3():Number{
      return testdynfinpublicClassInitializers.m;
    }
  }

}

package {
  import cherry.test.Assert;
  import testdynfinpublicClassInitializer.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var testInit= new testdyfinpublicClassInitializersWrap();
      Assert.eq("Result from for loop",1,testInit.MyNumber1());
      Assert.eq("Result from if else stt",2,testInit.MyNumber2());
      Assert.eq("Result from do loop",2,testInit.MyNumber3());
    }
  }
}
