/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/AccessDefaultPackageInterface.as

package
{
  public interface B{};
}

package A
{
  public class D implements B
  {
  }
}

package {
  import cherry.test.Assert;
  import A.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new D();
      Assert.eq("Using default package interface in other package", true, obj is B);
    }
  }
}
