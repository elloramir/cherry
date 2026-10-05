/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Expressions/asOperator/asOperator.as

package {
  import cherry.test.Assert;
  import asOper.*;
  import cherry.test.Assert;
  import cherry.test.Assert;
  import cherry.test.Assert;
  import cherry.test.Assert;
  import cherry.test.Assert;
  import cherry.test.Assert;

  function emptyFunction():* {}

  public class Main {
    public function Main() {
      var myClassA:TestClassA = new TestClassA();
      var myClassB:TestClassB = new TestClassB();
      var myClassC:TestClassC = new TestClassC();
      ;
      var emptyObject:Object = new Object();
      var myDate:Date = new Date(1977,8,24);
      var valueArr:Array = [{},"string","10",null,undefined,true,false,0,1,-1,1.23,-1.23,NaN,Infinity,emptyFunction,emptyObject,
        myClassA, myClassB,myClassC,myDate,Number.MAX_VALUE,Number.NEGATIVE_INFINITY,Number.POSITIVE_INFINITY,
        uint.MAX_VALUE,uint.MIN_VALUE,int.MAX_VALUE,int.MIN_VALUE,""];
      var valueDescArr:Array = ["{}",'"string"','"10"',"null","undefined","true","false","0","1","-1","1.23","-1.23","NaN","Infinity","emptyFunction",
        "emptyObject","myClassA","myClassB","myClassC","myDate","Number.MAX_VALUE",'Number.NEGATIVE_INFINITY','Number.POSITIVE_INFINITY',
        'uint.MAX_VALUE','uint.MIN_VALUE','int.MAX_VALUE','int.MIN_VALUE','"" (empty string)'];
      var typeArr:Array =     [String,Number,int,uint,Boolean,Object, Function,TestClassA,TestClassB,TestClassC,TestInterface,Date];
      var typeDescArr:Array = ["String","Number","int","uint","Boolean","Object","Function","TestClassA","TestClassB","TestClassC","TestInterface","Date"];
      var resultArr  = new Array(typeArr.length);
      var x:int = 0;
      resultArr[x++] =[null,      null,       null,   null,   null,{},        null,    null,      null,       null,   null,       null];
      resultArr[x++] =["string",  null,       null,   null,   null,"string",          null,    null,      null,       null,   null,       null];
      resultArr[x++] =["10",      null,       null,   null,   null,   "10",           null,    null,      null,       null,   null,       null];
      resultArr[x++] =[null,      null,       null,   null,   null,   null,           null,    null,      null,       null,   null,       null];
      resultArr[x++] =[null,      null,       null,   null,   null,   null,           null,    null,      null,       null,   null,       null];
      resultArr[x++] =[null,      null,       null,   null,   true,  true,            null,    null,      null,       null,   null,       null];
      resultArr[x++] =[null,      null,       null,   null, false,  false,            null,    null,      null,       null,   null,       null];
      resultArr[x++] =[null,      0,          0,      0,  null,   0,          null,    null,      null,       null,   null,       null];
      resultArr[x++] =[null,      1,          1,      1,  null,   1,          null,    null,      null,       null,   null,       null];
      resultArr[x++] =[null,      -1,         -1,     null,   null,   -1,         null,    null,      null,       null,   null,       null];
      resultArr[x++] =[null,      1.23,       null,   null,   null,   1.23,           null,    null,      null,       null,   null,       null];
      resultArr[x++] =[null,     -1.23,       null,   null,   null,  -1.23,           null,    null,      null,       null,   null,       null];
      resultArr[x++] =[null,      NaN,        null,   null,   null,   NaN,            null,    null,      null,       null,   null,       null];
      resultArr[x++] =[null,      Infinity,       null,   null,   null, Infinity,         null,    null,      null,       null,   null,       null];
      resultArr[x++] =[null,      null,       null,   null,   null,function Function():* {},function Function():* {},null,null,       null,   null,       null];
      resultArr[x++] =[null,      null,       null,   null,   null,'[object Object]',     null,    null,      null,       null,   null,       null];
      resultArr[x++] =[null,      null,       null,   null,   null,'[object TestClassA]',   null,'[object TestClassA]',   null,       null,   null,       null];
      resultArr[x++] =[null,      null,       null,   null,   null,'[object TestClassB]',   null,'[object TestClassB]','[object TestClassB]',null,    null,       null];
      resultArr[x++] =[null,      null,       null,   null,   null,'[object TestClassC]',   null,'[object TestClassC]','[object TestClassC]','[object TestClassC]','[object TestClassC]',null];
      resultArr[x++] =[null,      null,       null,   null,   null,'Sat Sep 24 00:00:00 GMT-0700 1977',           null,    null,      null,       null,   null,'Sat Sep 24 00:00:00 GMT-0700 1977'];
      resultArr[x++] =[null,1.79769313486231e+308,null,   null,   null,1.79769313486231e+308, null,    null,      null,       null,   null,       null];
      resultArr[x++] =[null,      -Infinity,      null,   null,   null,   -Infinity,          null,    null,      null,       null,   null,       null];
      resultArr[x++] =[null,      Infinity,       null,   null,   null,   Infinity,           null,    null,      null,       null,   null,       null];
      resultArr[x++] =[null,      4294967295,     null,   4294967295, null,   4294967295,         null,    null,      null,       null,   null,       null];
      resultArr[x++] =[null,      0,          0,      0,  null,   0,          null,    null,      null,       null,   null,       null];
      resultArr[x++] =[null,      2147483647,     2147483647,2147483647,null, 2147483647,     null,    null,      null,       null,   null,       null];
      resultArr[x++] =[null,      -2147483648,    -2147483648,null,   null,   -2147483648,            null,    null,      null,       null,   null,       null];
      resultArr[x++] =["",        null,       null,   null,   null,   "",         null,    null,      null,       null,   null,       null];
      var typeArrLength = typeArr.length;
      for (var i:int = 0; i < valueArr.length; i++) {
        for (var j:int = 0; j < typeArrLength; j++) {
          try {
            var result = (valueArr[i] as typeArr[j]);
            if (resultArr[i][j] === result) {
              result = true;
            } else if  (String(resultArr[i][j]) == String(result))  {
              result = true;
            }

          } catch (e) {
            result = e;
          } finally {
            if (valueArr[i]!=myDate || (typeArr[j]!=Date && typeArr[j]!=Object))
            Assert.eq("("+valueDescArr[i]+" as "+ typeDescArr[j]+") Expected: "+String(resultArr[i][j]),true,result);
          }

        }
      }
      var string:String = "string" as String;
      Assert.eq( "var string:String = 'string' as String", "string", string);
      var number:Number = "string" as Number;
      Assert.eq( "var number:Number = 'string' as Number", 0, number);
      var myint:int = "string" as int;
      Assert.eq( "var myint:int = 'string' as int", +0, myint);
      var myuint:uint = "string" as uint;
      Assert.eq( "var myuint:uint = 'string' as uint", +0, myuint);
      var boolean:Boolean = "string" as Boolean;
      Assert.eq( "var boolean:Boolean = 'string' as Boolean", false, boolean);
      var object:Object = "string" as Object;
      Assert.eq( "var object:Object = 'string' as Object", "string", object);
      var string2:String = null as String;
      Assert.eq( "var string:String = null as String", null, string2);
      var number2:Number = null as Number;
      Assert.eq( "var number:Number = null as Number", 0, number2);
      var myint2:int = null as int;
      Assert.eq( "var myint:int = null as int", +0, myint2);
      var myuint2:uint = null as uint;
      Assert.eq( "var myuint2:uint = null as uint", +0, myuint2);
      var boolean2:Boolean = null as Boolean;
      Assert.eq( "var boolean2:Boolean = null as Boolean", false, boolean2);
      var object2:Object = null as Object;
      Assert.eq( "var object2:Object = null as Object", null, object2);
      var string3:String = undefined as String;
      Assert.eq( "var string3:String = undefined as String", null, string3);
      var number3:Number = undefined as Number;
      Assert.eq( "var number3:Number = undefined as Number", 0, number3);
      var myint3:int = undefined as int;
      Assert.eq( "var myint3:int = undefined as int", +0, myint3);
      var myuint3:uint = undefined as uint;
      Assert.eq( "var myuint3:uint = undefined as uint", +0, myuint3);
      var boolean3:Boolean = undefined as Boolean;
      Assert.eq( "var boolean3:Boolean = undefined as Boolean", false, boolean3);
      var object3:Object = undefined as Object;
      Assert.eq( "var object3:Object = undefined as Object", null, object3);
      var string4:String = true as String;
      Assert.eq( "var string4:String = true as String", null, string4);
      var number4:Number = true as Number;
      Assert.eq( "var number4:Number = true as Number", 0, number4);
      var myint4:int = true as int;
      Assert.eq( "var myint4:int = true as int", 0, myint4);
      var myuint4:uint = true as uint;
      Assert.eq( "var myuint4:uint = true as uint", 0, myuint4);
      var boolean4:Boolean = true as Boolean;
      Assert.eq( "var boolean4:Boolean = true as Boolean", true, boolean4);
      var object4:Object = true as Object;
      Assert.eq( "var object4:Object = true as Object", true, object4);
      var string5:String = false as String;
      Assert.eq( "var string5:String = false as String", null, string5);
      var number5:Number = false as Number;
      Assert.eq( "var number5:Number = false as Number", 0, number5);
      var myint5:int = false as int;
      Assert.eq( "var myint5:int = false as int", +0, myint5);
      var myuint5:uint = false as uint;
      Assert.eq( "var myuint5:uint = false as uint", +0, myuint5);
      var boolean5:Boolean = false as Boolean;
      Assert.eq( "var boolean5:Boolean = false as Boolean", false, boolean5);
      var object5:Object = false as Object;
      Assert.eq( "var object5:Object = false as Object", false, object5);
      var string6:String = 1.23 as String;
      Assert.eq( "var string6:String = 1.23 as String", null, string6);
      var number6:Number = 1.23 as Number;
      Assert.eq( "var number6:Number = 1.23 as Number", 1.23, number6);
      var myint6:int = 1.23 as int;
      Assert.eq( "var myint6:int = 1.23 as int", 0, myint6);
      var myuint6:uint = 1.23 as uint;
      Assert.eq( "var myuint6:uint = 1.23 as uint", 0, myuint6);
      var boolean6:Boolean = 1.23 as Boolean;
      Assert.eq( "var boolean6:Boolean = 1.23 as Boolean", false, boolean6);
      var object6:Object = 1.23 as Object;
      Assert.eq( "var object6:Object = 1.23 as Object", 1.23, object6);
      var string7:String = -1.23 as String;
      Assert.eq( "var string7:String = -1.23 as String", null, string7);
      var number7:Number = -1.23 as Number;
      Assert.eq( "var number7:Number = -1.23 as Number", -1.23, number7);
      var myint7:int = -1.23 as int;
      Assert.eq( "var myint7:int = -1.23 as int", 0, myint7);
      var myuint7:uint = -1.23 as uint;
      Assert.eq( "var myuint7:uint = -1.23 as uint", 0, myuint7);
      var boolean7:Boolean = -1.23 as Boolean;
      Assert.eq( "var boolean7:Boolean = -1.23 as Boolean", false, boolean7);
      var object7:Object = -1.23 as Object;
      Assert.eq( "var object7:Object = -1.23 as Object", -1.23, object7);
      var string8:String = NaN as String;
      Assert.eq( "var string8:String = NaN as String", null, string8);
      var number8:Number = NaN as Number;
      Assert.eq( "var number8:Number = NaN as Number", NaN, number8);
      var myint8:int = NaN as int;
      Assert.eq( "var myint8:int = NaN as int", +0, myint8);
      var myuint8:uint = NaN as uint;
      Assert.eq( "var myuint8:uint = NaN as uint", +0, myuint8);
      var boolean8:Boolean = NaN as Boolean;
      Assert.eq( "var boolean8:Boolean = NaN as Boolean", false, boolean8);
      var object8:Object = NaN as Object;
      Assert.eq( "var object8:Object = NaN as Object", NaN, object8);
      Assert.eq( "null as Array as Array", null, (null as Array as Array));
      Assert.eq( "null as Boolean as Boolean", null, (null as Boolean as Boolean));
      Assert.eq( "null as Date as Date", null, (null as Date as Date));
      Assert.eq( "null as Function as Function", null, (null as Function as Function));
      Assert.eq( "null as Math as Math", null, (null as Math as Math));
      Assert.eq( "null as Number as Number", null, (null as Number as Number));
      Assert.eq( "null as Object as Object", null, (null as Object as Object));
      Assert.eq( "null as RegExp as RegExp", null, (null as RegExp as RegExp));
      Assert.eq( "null as String as String", null, (null as String as String));
      Assert.eq( "null as int as int", null, (null as int as int));
      Assert.eq( "null as uint as uint", null, (null as uint as uint));
      Assert.eq( "null as Array as Boolean as Date as Number as String ", null,
        (null as Array as Boolean as Date as Number as String ));
      Assert.eq( "'string' as String", "string", ("string" as String));
      Assert.eq( "'string' as Number", null, ("string" as Number));
      Assert.eq( "'string' as int", null, ("string" as int));
      Assert.eq( "'string' as uint", null, ("string" as uint));
      Assert.eq( "'string' as Boolean", null, ("string" as Boolean));
      Assert.eq( "'string' as Object", "string", ("string" as Object));
      Assert.eq( "null as String", null, (null as String));
      Assert.eq( "null as Number", null, (null as Number));
      Assert.eq( "null as int", null, (null as int));
      Assert.eq( "null as uint", null, (null as uint));
      Assert.eq( "null as Boolean", null, (null as Boolean));
      Assert.eq( "null as Object", null, (null as Object));
      Assert.eq( "undefined as String", null, (undefined as String));
      Assert.eq( "undefined as Number", null, (undefined as Number));
      Assert.eq( "undefined as int", null, (undefined as int));
      Assert.eq( "undefined as uint", null, (undefined as uint));
      Assert.eq( "undefined as Boolean", null, (undefined as Boolean));
      Assert.eq( "undefined as Object", null, (undefined as Object));
      Assert.eq( "true as String", null, (true as String));
      Assert.eq( "true as Number", null, (true as Number));
      Assert.eq( "true as int", null, (true as int));
      Assert.eq( "true as uint", null, (true as uint));
      Assert.eq( "true as Boolean", true, (true as Boolean));
      Assert.eq( "true as Object", true, (true as Object));
      Assert.eq( "false as String", null, (false as String));
      Assert.eq( "false as Number", null, (false as Number));
      Assert.eq( "false as int", null, (false as int));
      Assert.eq( "false as uint", null, (false as uint));
      Assert.eq( "false as Boolean", false, (false as Boolean));
      Assert.eq( "false as Object", false, (false as Object));
      Assert.eq( "1.23 as String", null, (1.23 as String));
      Assert.eq( "1.23 as Number", 1.23, (1.23 as Number));
      Assert.eq( "1.23 as int", null, (1.23 as int));
      Assert.eq( "1.23 as uint", null, (1.23 as uint));
      Assert.eq( "1.23 as Boolean", null, (1.23 as Boolean));
      Assert.eq( "1.23 as Object", 1.23, (1.23 as Object));
      Assert.eq( "-1.23 as String", null, (-1.23 as String));
      Assert.eq( "-1.23 as Number", -1.23, (-1.23 as Number));
      Assert.eq( "-1.23 as int", null, (-1.23 as int));
      Assert.eq( "-1.23 as uint", null, (-1.23 as uint));
      Assert.eq( "-1.23 as Boolean", null, (-1.23 as Boolean));
      Assert.eq( "-1.23 as Object", -1.23, (-1.23 as Object));
      Assert.eq( "NaN as String", null, (NaN as String));
      Assert.eq( "NaN as Number", NaN, (NaN as Number));
      Assert.eq( "NaN as int", null, (NaN as int));
      Assert.eq( "NaN as uint", null, (NaN as uint));
      Assert.eq( "NaN as Boolean", null, (NaN as Boolean));
      Assert.eq( "NaN as Object", NaN, (NaN as Object));
      try {
        var x = 13;
        var y:String = "";
        var z = (x as notAValidType);

      } catch(e) {
        y = e;
      } finally {
        Assert.eq( "as Type Error: (x as notAValidType)", "ReferenceError: Error #1065", Utils.referenceError(y) );
      }
      try {
        x = 13;
        var temp = "hello";
        y = "";
        z = (x as temp);

      } catch(e:TypeError) {
        y = e;
      } finally {
        Assert.eq( "as Type Error: temp='hello'; (x as temp)", "TypeError: Error #1009", Utils.typeError(y) );
      }
      Assert.eq( "null as Array", null, (null as Array));
      Assert.eq( "[1,1,1,1] as Array", "1,1,1,1", ([1,1,1,1] as Array).toString());
      Assert.eq( "var array = new Array('1'); array as Array", "1", (array = new Array('1'), (array as Array).toString()));
      Assert.eq( "Boolean as Array", null, (Boolean as Array));
      Assert.eq( "Date as Array", null, (Date as Array));
      Assert.eq( "Function as Array", null, (Function as Array));
      Assert.eq( "Math as Array", null, (Math as Array));
      Assert.eq( "Number as Array", null, (Number as Array));
      Assert.eq( "Object as Array", null, (Object as Array));
      Assert.eq( "String as Array", null, (String as Array));
      Assert.eq( "RegExp as Array", null, (RegExp as Array));
      Assert.eq( "int as Array", null, (int as Array));
      Assert.eq( "uint as Array", null, (uint as Array));
      Assert.eq( "null as Boolean", null, (null as Boolean));
      Assert.eq( "false as Boolean", false, (false as Boolean));
      Assert.eq( "true as Boolean", true, (true as Boolean));
      Assert.eq( "Array as Boolean", null, (Array as Boolean));
      Assert.eq( "Date as Boolean", null, (Date as Boolean));
      Assert.eq( "Function as Boolean", null, (Function as Boolean));
      Assert.eq( "Math as Boolean", null, (Math as Boolean));
      Assert.eq( "Number as Boolean", null, (Number as Boolean));
      Assert.eq( "Object as Boolean", null, (Object as Boolean));
      Assert.eq( "String as Boolean", null, (String as Boolean));
      Assert.eq( "RegExp as Boolean", null, (RegExp as Boolean));
      Assert.eq( "int as Boolean", null, (int as Boolean));
      Assert.eq( "uint as Boolean", null, (uint as Boolean));
      Assert.eq( "null as Date", null, (null as Date));
      Assert.eq( "undefined as Date", null, (undefined as Date));
      Assert.eq( "'test' as Date", null, ('test' as Date));
      Assert.eq( "'Wed Dec 31 16:00:00 GMT-0800 1969' as Date", null, ("Wed Dec 31 16:00:00 GMT-0800 1969" as Date));
      Assert.eq( "Array as Date", null, (Array as Date));
      Assert.eq( "Boolean as Date", null, (Boolean as Date));
      Assert.eq( "Function as Date", null, (Function as Date));
      Assert.eq( "Math as Date", null, (Math as Date));
      Assert.eq( "Number as Date", null, (Number as Date));
      Assert.eq( "Object as Date", null, (Object as Date));
      Assert.eq( "String as Date", null, (String as Date));
      Assert.eq( "''as Date", null, ("" as Date));
      Assert.eq( "RegExp as Date", null, (RegExp as Date));
      Assert.eq( "int as Date", null, (int as Date));
      Assert.eq( "uint as Date", null, (uint as Date));
      Assert.eq( "Date as Date", null, (Date as Date));
      Assert.eq( "null as Function ", null, (null as Function));
      Assert.eq( "null as Math", null, (null as Math));
      Assert.eq( "null as Number", null, (null as Number));
      Assert.eq( "1 as Number", 1, (1 as Number));
      Assert.eq( "1.66 as Number", 1.66, (1.66 as Number));
      Assert.eq( "-1.66 as Number", -1.66, (-1.66 as Number));
      Assert.eq( "null as Object", null, (null as Object));
      Assert.eq( "null as RegExp", null, (null as RegExp));
      Assert.eq( "null as String", null, (null as String));
      Assert.eq( "undefined as String", null, (undefined as String));
      Assert.eq( "'' as String", "undefined", ("undefined" as String));
      Assert.eq( "'foo' as String", "foo", ('foo' as String));
      Assert.eq( "new String('foo') as String", "foo", (new String('foo') as String));
      Assert.eq( "Array as String", null, (Array as String));
      Assert.eq( "Boolean as String", null, (Boolean as String));
      Assert.eq( "new Boolean(true) as String", null, (new Boolean(true) as String));
      Assert.eq( "Date as String", null, (Date as String));
      Assert.eq( "Function as String", null, (Function as String));
      Assert.eq( "Math as String", null, (Math as String));
      Assert.eq( "Number as String", null, (Number as String));
      Assert.eq( "Object as String", null, (Object as String));
      Assert.eq( "RegExp as String", null, (RegExp as String));
      Assert.eq( "int as String", null, (int as String));
      Assert.eq( "uint as String", null, (uint as String));
      Assert.eq( "null as int", null, (null as int));
      Assert.eq( "0 as int", 0, (0 as int));
      Assert.eq( "1 as int", 1, (1 as int));
      Assert.eq( "-1 as int", -1, (-1 as int));
      Assert.eq( "null as uint", null, (null as uint));
      Assert.eq( "0 as uint", 0, (0 as uint));
      Assert.eq( "1 as uint", 1, (1 as uint));
      Assert.eq( "100 as uint", 100, (100 as uint));
      Assert.eq( "-1 as uint", null, (-1 as uint));
    }
  }
}
