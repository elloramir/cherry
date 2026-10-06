/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/usenamespace/UNSReDefinPackage.as

package P {

  public namespace Baseball;

  public class Game{
    Baseball var teamName = "Giants";
    use namespace Baseball;
  }
}

package {
  import cherry.test.Assert;
  import P.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var game = new Game();
      Assert.eq( "Baseball var teamName = 'Giants'", "Giants", game.Baseball::teamName );
      var teamName = "Test";
      Assert.eq( "Baseball var teamName = 'Test'", "Test", teamName );
    }
  }
}
