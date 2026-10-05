/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Statements/for-each-in/eforeachin_001_500476.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  function ForIn_7( object:*):* {
    var result1 = 0;
    var result2 = 0;
    var result3 = 0;
    var result4 = 0;
    var i = 0;
    var property = new Array();

    for each( property[i++] in object ) {
      result2++;
      continue;
      result4++;
    }

    testcases[tc++] = Assert.eq(

      "verify statements in for loop are evaluated",
      true,
      result2 == i );

    testcases[tc++] = Assert.eq(

      "verify continue of labeled for each in loop",
      true,
      result4 == 0 );

  }

  var tc:*;
  var testcases:Array;

  public class Main {
    public function Main() {
      tc = 0;
      testcases = new Array();
      ForIn_7({ length:4, company:"netscape", year:2000, 0:"zero" });
    }
  }
}
