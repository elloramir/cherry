/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Super/SuperObject.as

package SuperObject {
  public class SuperObject {
    function SuperObject() {
      super()
    }
  }
}

package {
  import cherry.test.Assert;
  import SuperObject.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var so = new SuperObject();
      Assert.eq( "super statement initializes Object", 1, 1 );
    }
  }
}
