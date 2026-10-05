/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Interfaces/Example_9_3.as

package Example_9_3 {
  interface T {
    function f():*;
    function g():*;
  }

  class A implements T {
    public function f():* {
      return "a.T::f()";
    }
    public function g():* {
      return "a.g()";
    }
  }

  class B implements T {
    public function f():* {
      return "b.T::f()";
    }
    public function g():* {
      return "b.g()";
    }
  }

  public class ExampleTest {
    var a : A = new A();
    var b : B = new B();
    public function doTestPublic() : String {
      return a.f();
    }
    public function doTestNS1() : String {
      return a.g();
    }
    public function doTestIName() : String {
      return b.f();
    }
    public function doTestNS2() : String {
      return b.g();
    }
  }
}

package {
  import cherry.test.Assert;
  import Example_9_3.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var eg = new ExampleTest();
      Assert.eq("simple public implements", "a.T::f()", eg.doTestPublic());
      Assert.eq("simple namespace implements", "a.g()", eg.doTestNS1());
      Assert.eq("simple interface name implements", "b.T::f()", eg.doTestIName());
      Assert.eq("simple namespace implements", "b.g()", eg.doTestNS2());
    }
  }
}
