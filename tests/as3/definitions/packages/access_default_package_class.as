/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/AccessDefaultPackageClass.as

package
{
  public class B
  {
    public function C():*
    {
      return 3;
    }
  }
}

package A
{
  public var num2 = new B().C();
}

package {
  import cherry.test.Assert;
  import A.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      Assert.eq("Using default package class in other package", 3, A.num2);
    }
  }
}
