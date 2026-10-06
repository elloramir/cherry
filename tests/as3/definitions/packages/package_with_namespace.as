/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/PackageWithNamespace.as

package foo {

  public namespace fletch;

  public class A {

    fletch var lives = 'PASSED';
    public function getFletch():* {
      return fletch::lives;
    }
  }
}

package {
  import cherry.test.Assert;
  import foo.*;
  import cherry.test.Assert;
  var a:*;

  public class Main {
    public function Main() {
      use namespace fletch;
      Assert.eq( "namespace inside of package", "PASSED", (a = new A(), a.getFletch()));
    }
  }
}
