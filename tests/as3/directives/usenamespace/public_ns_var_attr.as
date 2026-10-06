/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/usenamespace/PublicNSVarAttr.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  class A{
    namespace Baseball;

    public var teamName="Public";
    Baseball var teamName="Giants"

    public function a1():*{
      return public::teamName
    }

    public function a2():*{
      return Baseball::teamName
    }

    public function a3():*{
      use namespace Baseball;
      return public::teamName
    }

    public function a4():*{
      use namespace Baseball;
      return Baseball::teamName
    }
  }

  public class Main {
    public function Main() {
      var obj:A = new A();
      Assert.eq( "public::teamName", "Public", obj.a1());
      Assert.eq( "Baseball::teamName", "Giants", obj.a2());
      Assert.eq( "public::teamName", "Public", obj.a3());
      Assert.eq( "Baseball::teamName", "Giants", obj.a4());
    }
  }
}
