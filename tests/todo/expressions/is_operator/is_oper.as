/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Expressions/isOperator/isOper.as

package isOper {
  public class TestClassA {}
}

package isOper {
  public class TestClassB extends TestClassA {}
}

package isOper {
  public class TestClassC extends TestClassB implements TestInterface {}
}

package isOper {
  public interface TestInterface {}
}

package {
  import cherry.test.Assert;
  import isOper.*;
  import cherry.test.Assert;

  function emptyFunction():* {}

  public class Main {
    public function Main() {
      var myClassA:TestClassA = new TestClassA();
      var myClassB:TestClassB = new TestClassB();
      var myClassC:TestClassC = new TestClassC();
      ;
      var emptyAnyObj:* = new Object();
      var undefinedVar:*;
      var emptyObject:Object = new Object();
      var myDate:Date = new Date(1977,8,24);
      var filledArr:Array = [0,1,2,3,4,5,6,7,"eight",new Object(),Math.PI,9,10];
      var emptyArr = [];
      var valueArr:Array = [{},"string","10",null,undefined,true,false,0,1,-1,1.23,-1.23,NaN,Infinity,emptyFunction,emptyObject,
        myClassA, myClassB,myClassC,myDate,Number.MAX_VALUE,Number.MIN_VALUE,Number.NEGATIVE_INFINITY,Number.POSITIVE_INFINITY,
        uint.MAX_VALUE,uint.MIN_VALUE,int.MAX_VALUE,int.MIN_VALUE,"",emptyAnyObj,undefinedVar,filledArr,emptyArr];
      var valueDescArr:Array = ["{}",'"string"','"10"',"null","undefined","true","false","0","1","-1","1.23","-1.23","NaN","Infinity","emptyFunction",
        "emptyObject","myClassA","myClassB","myClassC","myDate","Number.MAX_VALUE",'Number.MIN_VALUE','Number.NEGATIVE_INFINITY','Number.POSITIVE_INFINITY',
        'uint.MAX_VALUE','uint.MIN_VALUE','int.MAX_VALUE','int.MIN_VALUE','"" (empty string)',"empty * Obj","undefinedVar","filled Array","empty Array"];
      var typeArr:Array =     [String,Number,int,uint,Boolean,Object, Function,TestClassA,TestClassB,TestClassC,TestInterface,Date,Array];
      var typeDescArr:Array = ["String","Number","int","uint","Boolean","Object","Function","TestClassA","TestClassB","TestClassC","TestInterface","Date","Array"];
      var resultArr  = new Array(typeArr.length);
      var x:int = 0;
      resultArr[x++] =    [false, false,  false,  false,  false,  true,   false,      false,  false,      false,      false,  false,  false];
      resultArr[x++] =    [true,  false,  false,  false,  false,  true,   false,      false,  false,      false,      false,  false,  false];
      resultArr[x++] =    [true,  false,  false,  false,  false,  true,   false,      false,  false,      false,      false,  false,  false];
      resultArr[x++] =    [false, false,  false,  false,  false,  false,  false,      false,  false,      false,      false,  false,  false];
      resultArr[x++] =    [false, false,  false,  false,  false,  false,  false,      false,  false,      false,      false,  false,  false];
      resultArr[x++] =    [false, false,  false,  false,  true,   true,   false,      false,  false,      false,      false,  false,  false];
      resultArr[x++] =    [false, false,  false,  false,  true,   true,   false,      false,  false,      false,      false,  false,  false];
      resultArr[x++] =    [false, true,   true,   true,   false,  true,   false,      false,  false,      false,      false,  false,  false];
      resultArr[x++] =    [false, true,   true,   true,   false,  true,   false,      false,  false,      false,      false,  false,  false];
      resultArr[x++] =    [false, true,   true,   false,  false,  true,   false,      false,  false,      false,      false,  false,  false];
      resultArr[x++] =    [false, true,   false,  false,  false,  true,   false,      false,  false,      false,      false,  false,  false];
      resultArr[x++] =    [false, true,   false,  false,  false,  true,   false,      false,  false,      false,      false,  false,  false];
      resultArr[x++] =    [false, true,   false,  false,  false,  true,   false,      false,  false,      false,      false,  false,  false];
      resultArr[x++] =    [false, true,   false,  false,  false,  true,   false,      false,  false,      false,      false,  false,  false];
      resultArr[x++] =    [false, false,  false,  false,  false,  true,   true,       false,  false,      false,      false,  false,  false];
      resultArr[x++] =    [false, false,  false,  false,  false,  true,   false,      false,  false,      false,      false,  false,  false];
      resultArr[x++] =    [false, false,  false,  false,  false,  true,   false,      true,   false,      false,      false,  false,  false];
      resultArr[x++] =    [false, false,  false,  false,  false,  true,   false,      true,   true,       false,      false,  false,  false];
      resultArr[x++] =    [false, false,  false,  false,  false,  true,   false,      true,   true,       true,       true,   false,  false];
      resultArr[x++] =    [false, false,  false,  false,  false,  true,   false,      false,  false,      false,      false,  true,   false];
      resultArr[x++] =    [false, true,   false,  false,  false,  true,   false,      false,  false,      false,      false,  false,  false];
      resultArr[x++] =    [false, true,   false,  false,  false,  true,   false,      false,  false,      false,      false,  false,  false];
      resultArr[x++] =    [false, true,   false,  false,  false,  true,   false,      false,  false,      false,      false,  false,  false];
      resultArr[x++] =    [false, true,   false,  false,  false,  true,   false,      false,  false,      false,      false,  false,  false];
      resultArr[x++] =    [false, true,   false,  true,   false,  true,   false,      false,  false,      false,      false,  false,  false];
      resultArr[x++] =    [false, true,   true,   true,   false,  true,   false,      false,  false,      false,      false,  false,  false];
      resultArr[x++] =    [false, true,   true,   true,   false,  true,   false,      false,  false,      false,      false,  false,  false];
      resultArr[x++] =    [false, true,   true,   false,  false,  true,   false,      false,  false,      false,      false,  false,  false];
      resultArr[x++] =    [true,  false,  false,  false,  false,  true,   false,      false,  false,      false,      false,  false,  false];
      resultArr[x++] =    [false, false,  false,  false,  false,  true,   false,      false,  false,      false,      false,  false,  false];
      resultArr[x++] =    [false, false,  false,  false,  false,  false,  false,      false,  false,      false,      false,  false,  false];
      resultArr[x++] =    [false, false,  false,  false,  false,  true,   false,      false,  false,      false,      false,  false,  true];
      resultArr[x++] =    [false, false,  false,  false,  false,  true,   false,      false,  false,      false,      false,  false,  true];
      var typeArrLength = typeArr.length;
      for (var i:int = 0; i < valueArr.length; i++) {
        for (var j:int = 0; j < typeArrLength; j++) {
          Assert.eq(valueDescArr[i]+" is "+ typeDescArr[j],resultArr[i][j],(valueArr[i] is typeArr[j]));
        }
      }
    }
  }
}
