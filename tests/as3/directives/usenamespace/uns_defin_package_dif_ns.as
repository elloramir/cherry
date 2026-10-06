/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/usenamespace/UNSDefinPackageDifNs.as

package P {

  public namespace Football
  public namespace Baseball

  public class Game{

    use namespace Football;
    Football function whoplay():*{return "Joe"}
    use namespace Baseball;
    Baseball function whoplay():*{return "Steve"}
  }
}

package {
  import cherry.test.Assert;
  import P.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var game = new Game();
      Assert.eq( "Who is going to play = 'Joe'", "Joe", game.Football::whoplay());
      Assert.eq( "Who is going to play = 'Steve'", "Steve", game.Baseball::whoplay());
    }
  }
}
