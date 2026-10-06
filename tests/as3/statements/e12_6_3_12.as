/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Statements/e12_6_3_12.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  class A {
    var result = "PASSED";

    public function doTest():String {
      var aVar:*;
      for ( aVar in this ) {
        if (aVar == "aVar") {
          result = "FAILED"
        }
      };
      return result;
    }
  }
  function getTestCases():* {
    var array = new Array();
    var item = 0;

    var actualResult = new A().doTest();

    array[item++] = Assert.eq(

      "var result=''; for ( aVar in this ) { " +
      "if (aVar == 'aVar') {return a failure}; result",
      "PASSED",
      actualResult );

    return array;
  }

  public class Main {
    public function Main() {
      var testcases = getTestCases();
    }
  }
}
