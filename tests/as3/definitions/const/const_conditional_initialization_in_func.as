/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/const/ConstConditionalInitializationInFunc.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  function getNumber(cond:Boolean):Number
  {
    const num1:Number = (cond)? 3 : -3;
    return num1;
  }

  public class Main {
    public function Main() {
      Assert.eq("Conditional initiailization of const inside a function", -3, getNumber(false));
    }
  }
}
