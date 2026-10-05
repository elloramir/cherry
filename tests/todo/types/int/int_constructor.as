/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Types/Int/intConstructor.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  function getTestCases():* {
    var array = new Array();
    var item = 0;

    array[item++] = Assert.eq( "int()",                  0,          int() );
    array[item++] = Assert.eq( "int(void 0)",            0,  int(void 0) );
    array[item++] = Assert.eq( "int(null)",              0,          int(null) );
    array[item++] = Assert.eq( "int()",                  0,          int() );
    array[item++] = Assert.eq( "int(new int())",      0,          int( new int() ) );
    array[item++] = Assert.eq( "int(0)",                 0,          int(0) );
    array[item++] = Assert.eq( "int(1)",                 1,          int(1) );
    array[item++] = Assert.eq( "int(-1)",                -1,         int(-1) );
    array[item++] = Assert.eq( "int('string')",          0, int( "string") );
    array[item++] = Assert.eq( "int(new String())",      0,          int( new String() ) );
    array[item++] = Assert.eq( "int('')",                0,          int( "" ) );

    array[item++] = Assert.eq( "int(new MyObject(100))",  100,        int(new MyObject(100)) );

    return ( array );
  }
  function MyObject( value:*):* {
    this.value = value;
    this.valueOf = function():* { return this.value; }
  }

  public class Main {
    public function Main() {
      var testcases = new Array();
      testcases = getTestCases();
    }
  }
}
