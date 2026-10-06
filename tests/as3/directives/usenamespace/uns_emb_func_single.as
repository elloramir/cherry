/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/usenamespace/UNSEmbFuncSingle.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  class A {
    namespace Baseball;
    Baseball var teamName = "Giants";

    namespace Football;
    Football var teamName = "Angels";

    public function nsTest1():*{
      use namespace Baseball;
      return teamName;
    }

    public function nsTest2():*{
      use namespace Football;
      return teamName;
    }
  }

  public class Main {
    public function Main() {
      var obj:A = new A();
      Assert.eq( "Namespace defined in function", "Giants", obj.nsTest1() );
      Assert.eq( "Namespace defined in function", "Angels", obj.nsTest2() );
    }
  }
}
