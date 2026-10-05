/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/PackageWithInterface.as

package foo {
  public interface fletch {
    function lives():*;
  }

  public class erwin implements fletch {
    public function lives():*{return 'PASSED';}
  }
}

package {
  import cherry.test.Assert;
  import foo.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var FLETCHCLASS = new erwin();
      Assert.eq( "interface inside of package", "PASSED",FLETCHCLASS.lives() );
    }
  }
}
