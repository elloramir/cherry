/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Types/Int/intMinValue.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  function getTestCases():* {
    var array = new Array();
    var item = 0;

    var MIN_VAL = -2147483648;

    array[item++] = Assert.eq(   "int.MIN_VALUE",     MIN_VAL,    int.MIN_VALUE );

    array[item++] = Assert.eq(   "delete( int.MIN_VALUE )",                       false,      delete( int.MIN_VALUE) );
    delete( int.MIN_VALUE );
    array[item++] = Assert.eq(   "delete( int.MIN_VALUE ); int.MIN_VALUE",     MIN_VAL,    int.MIN_VALUE );

    var string = '';
    for ( var prop in int ) {
      string += ( prop == 'MIN_VALUE' ) ? prop : '';
    }

    array[item++] = Assert.eq(

      "var string = ''; for ( prop in int ) { string += ( prop == 'MIN_VALUE' ) ? prop : '' } string;",
      "",
      string
      );

    return ( array );
  }

  public class Main {
    public function Main() {
      var testcases = getTestCases();
    }
  }
}
