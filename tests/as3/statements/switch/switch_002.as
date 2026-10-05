/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Statements/switch/switch_002.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  function getTestCases():* {
    var array = new Array();
    var item = 0;

    SwitchTest( 10000000, 4 );
    SwitchTest( 10000001, 1 );
    SwitchTest( 10000002, 4 );
    SwitchTest( 10000003, 2 );
    SwitchTest( 0, 4 );

    function SwitchTest( input:uint, expect:uint ):* {
      var result = 0;

      switch ( input ) {
        case 10000001:
        result += 1;
        break;
        case 10000003:
        result += 2;
        break;
        default:
        result += 4;
        break;
      }

      array[item++] = Assert.eq(

        "switch with large case values and dense range: input is " + input,
        expect,
        result );
    }
    return array;
  }

  public class Main {
    public function Main() {
      var testcases = getTestCases();
    }
  }
}
