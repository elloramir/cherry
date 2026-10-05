/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/ClassOutsidePackage.as

package foo {

  public class fletch{
    public function lives():*{return 'PASSED';}
  }
}

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  class fletch {
    public function lives():* {return 'outside package';}
  }

  public class Main {
    public function Main() {
      var FLETCHCLASS = new fletch();
      Assert.eq( "class outside of package", "outside package",FLETCHCLASS.lives() );
    }
  }
}
