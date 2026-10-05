/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Types/Int/signed_unsigned.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  function isIntGreaterUint(p_int:int, puint:uint):Boolean { return p_int > puint; }
  function isUintGreaterInt(p_uint:uint, pint:int):Boolean { return p_uint > pint; }

  public class Main {
    public function Main() {
      var myInt:int;
      var myUint:uint;
      myInt = -30;
      myUint = 6;
      Assert.eq("isIntGreaterUint(-30, 6)", false, isIntGreaterUint(myInt, myUint));
      Assert.eq("isUintGreaterInt(6, -30)", true, isUintGreaterInt(myUint, myInt));
      myInt = 0xFFFFFFE2;
      myUint = 0x00000006;
      Assert.eq("isIntGreaterUint(0xFFFFFFE2, 0x00000006)", false, isIntGreaterUint(myInt, myUint));
      Assert.eq("isUintGreaterInt(0x00000006, 0xFFFFFFE2)", true, isUintGreaterInt(myUint, myInt));
      myInt = -1
      myUint = 0xFFFFFFF0;
      Assert.eq("isIntGreaterUint(-1, 0xFFFFFFF0)", false, isIntGreaterUint(myInt, myUint));
      Assert.eq("isUintGreaterInt(0xFFFFFFF0, -1)", true, isUintGreaterInt(myUint, myInt));
    }
  }
}
