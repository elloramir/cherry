/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Statements/switch/switch_001.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  function getTestCases():* {
    var array = new Array();
    var item = 0;

    SwitchTest( -2, 4 );
    SwitchTest( -1, 4 );
    SwitchTest( 0, 4 );
    SwitchTest( 1, 2 );
    SwitchTest( 2, 4 );
    SwitchTest( 4294967295, 4)

    function SwitchTest( input:uint, expect:uint ):* {
      var result = 0;

      switch ( input ) {
        case -1:

        result += 1;
        break;
        case 1:
        result += 2;
        break;
        default:
        result += 4;
        break;
      }

      array[item++] = Assert.eq(

        "switch with negative value cases: input is " + input,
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
