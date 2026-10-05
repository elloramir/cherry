/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Expressions/e11_2_2_1.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  class MyClass{

    var MyFirstNumber:Number=0;
    var MySecondNumber:Number=0;

    public function MyClass(a:Number,b:Number){
      MyFirstNumber = a;
      MySecondNumber = b;

    }

    public function MyNumberOne():Number{
      return MyFirstNumber;
    }

    public function MyNumberTwo():Number{
      return MySecondNumber;
    }

  }
  function getTestCases():* {
    var array = new Array();
    var item = 0;

    array[item++] = Assert.eq(
      "(new TestFunction(0,1,2,3,4,5)).length",
      6,
      (new TestFunction(0,1,2,3,4,5)).length );

    var myclass = new MyClass(10,20);

    array[item++] = Assert.eq(
      "new operator used to create objects",
      10,
      myclass.MyNumberOne() );

    array[item++] = Assert.eq(
      "new operator used to create objects",
      20,
      myclass.MyNumberTwo() );

    array[item++] = Assert.eq(
      "new operator used to create objects",
      "[object MyClass]",
      myclass+"" );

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
