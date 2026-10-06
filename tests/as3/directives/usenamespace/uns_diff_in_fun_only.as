/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/usenamespace/UNSDiffInFunOnly.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;
  var teamName:*;

  class A{

    namespace Baseball;
    namespace Football;

    Baseball var teamName = "Giants";
    Football var teamName = "Chargers";

    public function a1():*{
      return teamName
    }

    use namespace Baseball;

    public function getTeam():*{
      use namespace Football;
      return Football::teamName;
    }

    public function a2():*{
      return teamName
    }
  }

  public class Main {
    public function Main() {
      var obj:A = new A();
      Assert.eq( "variable ", "Giants", obj.a1());
      Assert.eq( "function getTeam called use namespace locally", "Chargers", obj.getTeam() );
      Assert.eq( "use namespace outside of function after function call", "Giants", obj.a2() );
    }
  }
}
