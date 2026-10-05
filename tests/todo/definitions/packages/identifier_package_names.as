/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/IdentifierPackageNames.as

package dynamic {}

package each {}

package final {}

package get {}

package namespace {}

package override {}

package set {}

package static {}

package Array {}

package Boolean {}

package int {}

package Number {}

package String {}

package uint {}

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      Assert.eq( "Identifiers used as package names, should always compile.", true, true);
    }
  }
}
