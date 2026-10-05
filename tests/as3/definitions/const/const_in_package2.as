/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/const/ConstInPackage2.as

package TestPackage
{
  public const num1 = 1;
  public const num2 = 2;
}

package {
  import cherry.test.Assert;
  import TestPackage.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var num1 = 3;
      var num2 = 4;
      Assert.eq("const in package with fully qualified name", 3, TestPackage.num1 + TestPackage.num2);
    }
  }
}
