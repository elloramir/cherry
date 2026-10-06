/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/usenamespace/UNSFuncMultipleAttr.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  class A{
    namespace Baseball;
    namespace Football;
    namespace Basketball;
    namespace Public;

    Football var teamName = "Chargers";

    use namespace Baseball;

    Baseball var teamColor = "blue";
    Basketball var teamName = "basketball";
    Football var teamColor = "yellow";

    Football function getTeam():*{
      use namespace Football;
      return teamName;
    }

    public function a1():*{
      return Football::getTeam();
    }

    public function a2():*{
      return teamColor ;
    }
  }

  public class Main {
    public function Main() {
      var obj:A = new A();
      Assert.eq( "function getTeam called use namespace locally", "Chargers", obj.a1());
      Assert.eq( "Property teamColor called use namespace locally", "blue", obj.a2() );
    }
  }
}
