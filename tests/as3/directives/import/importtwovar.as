/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/Import/Importtwovar.as

package Importtwovar {

  public var x = 3

}

package Packagvars {

  public var y = 4
}

package {
  import cherry.test.Assert;
  import Importtwovar.x;
  import Packagvars.y;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      Assert.eq("Variable from package one", 3, x);
      Assert.eq("Variable from package two", 4, y);
    }
  }
}
