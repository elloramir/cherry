/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/FunctionOutsidePackage.as

package foo{
  public function fletch():*{ return 'PASSED'; }
}

package {
  import cherry.test.Assert;
  import foo.*;
  import cherry.test.Assert;

  function fletch2():*{ return 'PASSED2'; }

  public class Main {
    public function Main() {
      Assert.eq( "function inside of package", "PASSED",fletch() );
      Assert.eq( "function outside of package", "PASSED2",fletch2() );
    }
  }
}
