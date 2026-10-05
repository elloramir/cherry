/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/const/ConstConditionalInitializationInClass.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  class MagicBall
  {
    const num1:Number;

    function MagicBall(cond:Boolean)
    {
      num1 = (cond)? 6 : -8;
    }

    function getNumber():Number
    {
      return num1;
    }
  }

  public class Main {
    public function Main() {
      Assert.eq("Conditional initiailization of const inside a class constructor", -8, new MagicBall(false).getNumber());
    }
  }
}
