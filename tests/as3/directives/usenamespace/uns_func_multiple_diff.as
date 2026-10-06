/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/usenamespace/UNSFuncMultipleDiff.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  class A{
    namespace Baseball;
    namespace Basketball;
    namespace Hockey;

    Baseball var teamName = "Giants";
    Basketball var teamName = "Kings";
    Hockey var teamName = "Sharks";

    public function getTeam1():*{
      use namespace Baseball;
      return Baseball::teamName;
    }

    public function getTeam2():*{
      use namespace Basketball;
      return Basketball::teamName;
    }

    public function getTeam3():*{
      use namespace Hockey;
      return Hockey::teamName;
    }
  }

  public class Main {
    public function Main() {
      var obj:A = new A();
      Assert.eq( "function getTeam1():*{use namespace Baseball}", "Giants", obj.getTeam1() );
      Assert.eq( "function getTeam2():*{use namespace Basketball}", "Kings", obj.getTeam2() );
      Assert.eq( "function getTeam3():*{use namespace Hockey}", "Sharks", obj.getTeam3() );
    }
  }
}
