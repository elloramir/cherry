/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/usenamespace/PublicNSFuncAttr.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  class A{
    public namespace Baseball;

    public function getTeam():* { return "Public"; }
    Baseball function getTeam():* { return "Giants";}

    public function a1():*{
      return Baseball::getTeam();
    }

    public function a2():*{
      use namespace Baseball
      return public::getTeam();
    }
    public function a3():*{
      use namespace Baseball
      return Baseball::getTeam();
    }

  }

  public class Main {
    public function Main() {
      var obj:A = new A();
      Assert.eq( "public::getTeam() - no namespace loaded", "Public", obj.getTeam());
      Assert.eq( "Baseball::getTeam() - no namespace loaded", "Giants", obj.a1());
      Assert.eq( "public::getTeam() - after use namespace Baseball", "Public", obj.a2());
      Assert.eq( "getTeam() - after use namespace Baseball", "Giants", obj.a3());
    }
  }
}
