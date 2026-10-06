/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Types/Int/intIs.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  function getTestCases():* {
    var array = new Array();
    var item = 0;

    var c = 0;
    array[item++] = Assert.eq( "var c=0;c is int",true, c is int );
    array[item++] = Assert.eq( "0 is int",true, 0 is int );

    var d = 1;
    array[item++] = Assert.eq( "var d=1;d is int",true, d is int );
    array[item++] = Assert.eq( "1 is int",true, 1 is int );

    var e = uint.MAX_VALUE;
    array[item++] = Assert.eq( "var e=uint.MAX_VALUE;e is int",false, e is int );
    array[item++] = Assert.eq( "uint.MAX_VALUE is int",false, uint.MAX_VALUE is int );
    array[item++] = Assert.eq( "4294967295 is int",false, 4294967295 is int );

    var f:int = -1;
    array[item++] = Assert.eq( "var f=-1;f is int",true, f is int );
    array[item++] = Assert.eq( "-1 is int",true, -1 is int );

    var g:int = int.MAX_VALUE;
    array[item++] = Assert.eq( "var g=int.MAX_VALUE;g is int",true, g is int );
    array[item++] = Assert.eq( "int.MAX_VALUE is int",true, int.MAX_VALUE is int );
    array[item++] = Assert.eq( "2147483647 is int",true, 2147483647 is int );

    return ( array );
  }

  public class Main {
    public function Main() {
      var testcases = getTestCases();
    }
  }
}
