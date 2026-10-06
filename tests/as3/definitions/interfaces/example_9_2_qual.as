/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Interfaces/Example_9_2_qual.as

package Example_9_2_qual {

  interface I {
    function m():*;
  }

  class A implements I {
    public function m():* {
      return "a.I::m()";
    }
  }

  public class ExampleTest {
    var x : A = new A;
    public function doTest() : String {
      return x.I::m();
    }
  }

}

package {
  import cherry.test.Assert;
  import Example_9_2_qual.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var eg = new ExampleTest();
      Assert.eq("simple implements, method call", "a.I::m()", eg.doTest());
    }
  }
}
