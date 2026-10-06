/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/const/ConstAndClassFuncArgWithSameName2.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  class Test
  {
    const num1:Number = 1;
    const num2:Number = 3;

    function getNumber(num1:Number, num2:Number):*
    {
      return this.num1 + this.num2;
    }
  }

  public class Main {
    public function Main() {
      var obj:Test = new Test();
      Assert.eq("const and class function arg with same name, access const with this.  should return the sum of function arg", 4, obj.getNumber(1, 1));
    }
  }
}
