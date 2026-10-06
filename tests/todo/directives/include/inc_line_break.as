/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/Include/IncLineBreak.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;
  var incFunc:*;
  var include:*;

  public class Main {
    public function Main() {
      include
      "Include.txt"
      Assert.eq( "Check if the Include directive works with line breaks in the directive keyword and content:", "incFunc", incFunc() );
    }
  }
}
