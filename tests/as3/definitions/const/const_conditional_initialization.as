/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/const/ConstConditionalInitialization.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var cond:Boolean = true;
      const num1:Number = (cond)? 3 : 0;
      Assert.eq("Conditional initiailization of const", 3, num1);
    }
  }
}
