/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Expressions/e11_2_4.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  class MyClass{}
  function getTestCases():* {
    var array = new Array();
    var item = 0;

    var arr = new Array();

    array[item++] = Assert.eq(
      "arr.length",
      0,
      arr.length );

    trace(arr);

    array[item++] = Assert.eq(
      "Returning empty list of value of arr",
      '',
      arr.toString() );

    function MyFunction():String{
      return "Hi!";
    }

    array[item++] = Assert.eq(
      "MyFunction",
      "Hi!",
      MyFunction() );

    var arr1 = new Array(1,2,3,4,5);

    array[item++] = Assert.eq(
      "arr1.length",
      5,
      arr1.length );

    function MyFunction2(a:*,b:*,c:*,d:*,e:*):Number{
      return a+b+c+d+e;
    }

    array[item++] = Assert.eq(
      "MyFunction2 with 5 arguments",
      15,
      MyFunction2(1,2,3,4,5));
    var myvar1:Number = 1;
    var myvar2:Number =10;
    function foo():Number{
      myvar1 = myvar1+myvar2;
      return myvar1;
    }

    function goo():Number{
      myvar2 = myvar2*10;
      return myvar2;
    }

    function MyFunction3(d:*,e:*,f:*):Number{
      return f;
    }

    array[item++] = Assert.eq(
      "MyFunction3 with 3 arguments",
      111,
      MyFunction3(foo(),goo(),myvar1+myvar2));

    var arr2 = new Array(foo(),goo(),myvar1+myvar2);

    array[item++] = Assert.eq(
      "arr2.length",
      3,
      arr2.length );

    array[item++] = Assert.eq(
      "arr2[0]",
      111,
      arr2[0] );

    array[item++] = Assert.eq(
      "arr2[1]",
      1000,
      arr2[1] );

    array[item++] = Assert.eq(
      "arr2[2]",
      1111,
      arr2[2] );

    var myclass = new MyClass();

    function MyFunction4(a:*,b:*,c:*,d:*,e:*,f:*):void{}

    array[item++] = Assert.eq(
      "MyFunction3 with 3 arguments",
      11111,
      MyFunction3(foo(),goo(),myvar1+myvar2));

    var arr3 = new Array(1,"string",foo(),[1,2,3],true);

    array[item++] = Assert.eq(
      "arr3.length",
      5,
      arr3.length );

    array[item++] = Assert.eq(
      "arr3[0]",
      1,
      arr3[0] );

    array[item++] = Assert.eq(
      "arr3[1]",
      "string",
      arr3[1] );

    array[item++] = Assert.eq(
      "arr3[2]",
      11111,
      arr3[2] );

    array[item++] = Assert.eq(
      "arr3[3]",
      "1,2,3",
      arr3[3]+"" );

    array[item++] = Assert.eq(
      "arr3[4]",
      true,
      arr3[4]);

    var k:Number;
    var l:String;
    var m:Array;
    var p:Number;
    var n:Boolean;
    var q:String;
    var r:Number;

    function MyFunction4(a:*,b:*,c:*,d:*,e:*,g:*,h:*):String{
      k=a;
      l=b;
      m=c;
      n=e;
      p=d;
      q=g;
      r=h;
      return "passed";
    }

    array[item++] = Assert.eq(
      "Function with arguments of different data types",
      "passed",
      MyFunction4(1,"string",[2,3,4],goo(),false,null,void 0));

    array[item++] = Assert.eq(
      "Function with arguments of different data types",
      1,
      k);

    array[item++] = Assert.eq(
      "Function with arguments of different data types",
      1,
      k);
    array[item++] = Assert.eq(
      "Function with arguments of different data types",
      100000,
      p);

    array[item++] = Assert.eq(
      "Function with arguments of different data types",
      false,
      n);

    array[item++] = Assert.eq(
      "Function with arguments of different data types",
      null,
      q);

    array[item++] = Assert.eq(
      "Function with arguments of different data types",
      NaN,
      r);
    return array;
  }
  function TestFunction():* {
    return arguments;
  }

  public class Main {
    public function Main() {
      var testcases = getTestCases();
    }
  }
}
