/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/PackageWithImport.as

package test{
  public var a = 'PASSED';
}

package foo{
  import test.*;
  public var b = a;
}

package {
  import cherry.test.Assert;
  import foo.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      Assert.eq( "import inside of package", "PASSED",b );
    }
  }
}
