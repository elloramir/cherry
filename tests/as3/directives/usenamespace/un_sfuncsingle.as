/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/usenamespace/UNSfuncsingle.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  class A{

    namespace Baseball;
    namespace Basketball;
    namespace Hockey;

    Baseball function getTeam():*{
      return "Giants";
    }
    Basketball function getTeam():*{
      return "Kings";
    }
    Hockey function getTeam():*{
      return "Sharks";
    }
    public function a1():*{
      return Baseball::getTeam()
    }
    public function a2():*{
      return Hockey::getTeam()
    }
    public function a3():*{
      use namespace Basketball;
      return getTeam()
    }
  }

  public class Main {
    public function Main() {
      var obj:A = new A();
      Assert.eq( "Baseball function getTeam()", "Giants", obj.a1());
      Assert.eq( "Hockey function getTeam()", "Sharks", obj.a2());
      Assert.eq( "Basketball function getTeam()", "Kings", obj.a3());
    }
  }
}
