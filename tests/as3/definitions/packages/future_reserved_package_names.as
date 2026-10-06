/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/FutureReservedPackageNames.as

package abstract {}

package debugger {}

package enum {}

package native {}

package synchronized {}

package throws {}

package transient {}

package volatile {}

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      Assert.eq( "Future Reserved Words used as package names, should always compile.", true, true);
    }
  }
}
