/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/Import/Importvar.as

package Importvar {

  public var pubArray:Array = new Array(1, 2, 3);

}

package {
  import cherry.test.Assert;
  import Importvar.pubArray;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var arr:Array = new Array(1, 2, 3);
      Assert.eq( "PubArray",arr.toString(), pubArray.toString());
    }
  }
}
