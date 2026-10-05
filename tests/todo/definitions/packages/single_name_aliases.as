/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/SingleNameAliases.as

package SingleNameAliases {

  public class A {
    public function whoAmI():String {
      return "A";
    }

  }
}

package SingleNameAliases {

  public class B {
    public function whoAmI():String {
      return "B";
    }

  }
}

package {
  import cherry.test.Assert;
  import SingleNameAliases.*;
  import cherry.test.Assert;

  var a:*;
  var b:*;

  public class Main {
    public function Main() {
      var classA = SingleNameAliases.A;
      var classB = SingleNameAliases.B;
      a = new classA();
      b = new classB();
      Assert.eq("Calling function on single name alias instance", "A", a.whoAmI());
      Assert.eq("Calling function on single name alias instance", "B", b.whoAmI());
    }
  }
}
