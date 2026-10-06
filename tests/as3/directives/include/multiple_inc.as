/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/Include/MultipleInc.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      include "Include.txt"
      include "Include1.txt"
      include "./MultipleInc/Include2.txt"
      Assert.eq( "Check if a multiple files can be included:", "incFunc", incFunc() );
      Assert.eq( "Check if a multiple files can be included:", "incFunc1", incFunc1() );
      Assert.eq( "Check if a multiple files can be included:", "incFunc2", incFunc2() );
    }
  }
}
