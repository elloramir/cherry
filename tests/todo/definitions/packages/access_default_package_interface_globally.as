/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/AccessDefaultPackageInterfaceGlobally.as

package
{
  public interface B{};
}

package {
  import cherry.test.Assert;
  import A.*;
  import cherry.test.Assert;

  class D implements B
  {
  }

  public class Main {
    public function Main() {
      var obj = new D();
      Assert.eq("Using default package interface globally", true, obj is B);
    }
  }
}
