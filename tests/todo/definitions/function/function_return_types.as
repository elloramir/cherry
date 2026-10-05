/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Function/functionReturnTypes.as

package functionReturnTypes {
  public class TestClassA {}
}

package functionReturnTypes {
  public class TestClassB extends TestClassA {}
}

package functionReturnTypes {
  public class TestClassC extends TestClassB implements TestInterface {}
}

package functionReturnTypes {
  public interface TestInterface {}
}

package {
  import cherry.test.Assert;
  import functionReturnTypes.*;
  import cherry.test.Assert;

  function emptyFunction():* {}
  function returnArg(arg:*):* {return arg;}
  function populateResults():* {
    var x=0;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = false;
    resultArr[x++] = false;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = false;
    resultArr[x++] = false;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = false;
    resultArr[x++] = false;
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = true;
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = false;
    resultArr[x++] = false;
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = false;
    resultArr[x++] = false;
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = true;
    resultArr[x++] = true;
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = false;
    resultArr[x++] = false;
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = true;
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = false;
    resultArr[x++] = false;
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = true;
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
    resultArr[x++] = 'TypeError: Error #1034';
  }

  var resultArr:Array;

  public class Main {
    public function Main() {
      var myClassA:TestClassA = new TestClassA();
      var myClassB:TestClassB = new TestClassB();
      var myClassC:TestClassC = new TestClassC();
      ;
      var emptyObject:Object = new Object();
      var myDate:Date = new Date(1977,8,24);
      var valueArr:Array = [{},"string","10",null,undefined,true,false,0,1,-1,1.23,-1.23,NaN,Infinity,emptyFunction,emptyObject,
        myClassA, myClassB,myClassC,myDate,Number.MAX_VALUE,Number.MIN_VALUE,Number.NEGATIVE_INFINITY,Number.POSITIVE_INFINITY,
        uint.MAX_VALUE,uint.MIN_VALUE,int.MAX_VALUE,int.MIN_VALUE,""];
      var valueDescArr:Array = ["{}",'"string"','"10"',"null","undefined","true","false","0","1","-1","1.23","-1.23","NaN","Infinity","emptyFunction",
        "emptyObject","myClassA","myClassB","myClassC","myDate","Number.MAX_VALUE",'Number.MIN_VALUE','Number.NEGATIVE_INFINITY',
        'Number.POSITIVE_INFINITY','uint.MAX_VALUE','uint.MIN_VALUE','int.MAX_VALUE','int.MIN_VALUE','"" (empty string)'];
      var typeArr:Array =[String,Number,int,uint,Boolean,Object,Function,TestClassA,TestClassB,TestClassC,Date];
      var typeDescArr:Array = ["String","Number","int","uint","Boolean","Object","Function","TestClassA","TestClassB","TestClassC","Date"];
      var funcArr:Array = new Array();
      funcArr[0]  = function (arg:*):String {return arg;}
      funcArr[1]  = function (arg:*):Number {return arg;}
      funcArr[2]  = function (arg:*):int {return arg;}
      funcArr[3]  = function (arg:*):uint {return arg;}
      funcArr[4]  = function (arg:*):Boolean {return arg;}
      funcArr[5]  = function (arg:*):Object {return arg;}
      funcArr[6]  = function (arg:*):Function {return arg;}
      funcArr[7]  = function (arg:*):TestClassA {return arg;}
      funcArr[8]  = function (arg:*):TestClassB {return arg;}
      funcArr[9]  = function (arg:*):TestClassC {return arg;}
      funcArr[10] = function (arg:*):Date {return arg;}
      var result:*;
      resultArr = new Array();
      populateResults();
      var resultCounter = 0;
      for (var i=0; i<funcArr.length; i++) {
        for (var j=0; j<valueArr.length; j++) {
          try {
            result = funcArr[i](valueArr[j]) is typeArr[i];
          } catch (e) {
            result = e;
          } finally {
            Assert.eq("return type: "+ typeDescArr[i] + " arg: "+valueDescArr[j], String(resultArr[resultCounter++]), String(result).substr(0,22));

          }
        }
      }
    }
  }
}
