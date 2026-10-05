/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/const/ConstInPackageWithClass.as

package TestPackage
{
  public const num1 = 1;
  public const num2 = 2;

  public class Test
  {
    public function getNumber():*
    {
      return num1 + num2;
    }
  }
}

package {
  import cherry.test.Assert;
  import TestPackage.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj:Test = new Test();
      Assert.eq("const in package with class", 3, obj.getNumber());
    }
  }
}
