/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/usenamespace/NSReturnedByFunc.as

package P {

  public class C {
    namespace ns2 = "flowershop.com";
    ns2 var flower = "Gerbera Daisy";

    function defineNamespace():* {
      namespace Flowershop = "flowershop.com";
      return Flowershop;
    }
    public function getFlower():* {
      ns = defineNamespace();
      return ns::flower;
    }
  }

}

package {
  import cherry.test.Assert;
  import P.*;
  import cherry.test.Assert;
  var Flowershop:*;
  var flower:*;
  var ns:*;

  public class Main {
    public function Main() {
      var c = new C();
      Assert.eq("Namespace variable with namespace returned by a function", "Gerbera Daisy", c.getFlower());
    }
  }
}
