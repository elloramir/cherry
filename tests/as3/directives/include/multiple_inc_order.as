/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/Include/MultipleIncOrder.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      include "./MultipleIncOrder/Include1.txt"
      include "./MultipleIncOrder/Include2.txt"
      Assert.eq( "Include two files with same function name, second include takes precedence", "incFunc2", incFunc() );
    }
  }
}
