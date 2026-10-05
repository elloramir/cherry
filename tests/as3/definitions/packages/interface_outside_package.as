/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/InterfaceOutsidePackage.as

package foo {
  public interface fletch {
    function lives():*;
  }

}

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  interface fletch {
    function lives():*;
  }
  class erwin implements fletch {
    public function lives():*{return 'outside of package';}
  }

  public class Main {
    public function Main() {
      var FLETCHCLASS = new erwin();
      Assert.eq( "interface outside of package", "outside of package", FLETCHCLASS.lives() );
    }
  }
}
