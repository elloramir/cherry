/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/usenamespace/UNSFuncDiffAttr.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;
  var teamName:*;

  namespace Football;
  class Game{

    public namespace Baseball;
    public namespace Football;

    public function getTeam():*{
      teamName = "Dummy";
      return teamName;
    }

    Football function getTeam():*{
      var teamName = "Chargers";
      return teamName;
    }

    Baseball function getTeam():*{
      var teamName = "Giants";
      return teamName;
    }

    public function accgetTeam1():*{
      return Football::getTeam()
    }
    public function accgetTeam2():*{
      return Baseball::getTeam()
    }
  }

  public class Main {
    public function Main() {
      var obj:Game = new Game();
      Assert.eq( "function getTeam called", "Dummy", obj.getTeam());
      Assert.eq( "function getTeam called", "Chargers", obj.accgetTeam1() );
      Assert.eq( "function getTeam called", "Giants", obj.accgetTeam2() );
    }
  }
}
