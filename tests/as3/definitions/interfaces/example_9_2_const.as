/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Interfaces/Example_9_2_const.as

package Example_9_2_const {

  interface I { function f():*; }

  class A implements I {
    public function f():* {
      return "A::f";
    }
  }
  var a : A = new A();
  public class ExampleTest {
    public function doTest() : String {
      return a.I::f();
    }
  }

}

package {
  import cherry.test.Assert;
  import Example_9_2_const.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var eg = new ExampleTest();
      Assert.eq("implements via name of the interface", "A::f", eg.doTest());
    }
  }
}
