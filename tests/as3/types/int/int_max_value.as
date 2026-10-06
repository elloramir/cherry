/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Types/Int/intMaxValue.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  function getTestCases():* {
    var array = new Array();
    var item = 0;

    array[item++] = Assert.eq(  "int.MAX_VALUE",      2147483647,     int.MAX_VALUE );



    return ( array );
  }

  public class Main {
    public function Main() {
      var testcases = getTestCases();
    }
  }
}
