/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/NamespaceOutsidePackage.as

package foo {

  class goo {
    public namespace fletch;

    fletch var lives = 'PASSED';
    use namespace fletch;
    public function returnLives():* {
      return fletch::lives;
    }
  }
}

package {
  import cherry.test.Assert;
  import cherry.test.Assert;
  var g:*;

  class goo {
    public namespace fletch;
    fletch var lives = 'ns variable outside package';

    use namespace fletch;
    public function returnLives():* {
      return fletch::lives;
    }
  }

  public class Main {
    public function Main() {
      Assert.eq( "namespace outside of package", 'ns variable outside package', (g = new goo(), g.returnLives()));
    }
  }
}
