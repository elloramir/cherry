/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/usenamespace/NsExpressionRef.as

package {

  import cherry.test.Assert;

  public namespace Football
  public namespace Baseball

  public class Game {
    Football var n =  "Joe"
    Baseball var n =  "Steve"
  }

  var g = new Game();

  Assert.eq( "Football::['n']", "Joe", g.Football::['n']);

  Assert.eq( "Baseball::['n']", "Steve", g.Baseball::['n']);

}

package {
  import cherry.test.Assert;

  public class Main {
    public function Main() {
    }
  }
}
