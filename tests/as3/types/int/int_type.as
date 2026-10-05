/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Types/Int/intType.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  function getTestCases():* {
    var array = new Array();
    var item = 0;

    var i:int = 3;
    var result:*;
    try{
      result = typeof i;
    } catch (e) {
      result = "exception thrown";
    } finally {
      array[item++] = Assert.eq( "typeof i:int = 3",        "number",        result );
    }

    var ni:int = -1;
    result = typeof ni;
    array[item++] = Assert.eq( "typeof i:int = -1",        "number",        result );

    return ( array );
  }

  public class Main {
    public function Main() {
      var testcases = getTestCases();
    }
  }
}
