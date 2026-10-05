/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/const/ConstAndFunctionArgWithSameName.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  function getNumber(num1:Number, num2:Number):*
  {
    return num1 + num2;
  }

  const num1:Number = 1;
  const num2:Number = 3;

  public class Main {
    public function Main() {
      Assert.eq("const and function arg with same name.  should return the sum of function arg", 2, getNumber(1, 1));
    }
  }
}
