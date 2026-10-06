/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Interfaces/Example_9_4.as

package Example_9_4 {

  interface T {
    function f():*;
  }

  interface U {
    function f():*;
    function g():*;
  }

  interface V extends T, U {
    function h():*;
  }

  class A implements V {
    public function f():* {
      return "a.{T,U}::f()";
    }
    public function g():* {
      return "a.U::g()";
    }
    public function h():* {
      return "a.V::h()";
    }
  }

  public class ExampleTest {
    var a : A = new A;
    var t : T = a;
    var u : U = a;
    var v : V = a;
    var o = a;
    public function doUniqueTest() : String {
      return t.f() + "," + u.g();
    }
    public function doBlendTest() : String {
      return v.g() + "," + v.h();
    }
    public function doImplementsTest() : String {
      return a.g() + "," + a.U::f();
    }
    public function doUntypedTest() : String {
      return o.T::f();
    }
  }
}

package {
  import cherry.test.Assert;
  import Example_9_4.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var eg = new ExampleTest();
      Assert.eq("unique references via interface parent types", "a.{T,U}::f(),a.U::g()", eg.doUniqueTest());
      Assert.eq("references via blended interface parent type", "a.U::g(),a.V::h()", eg.doBlendTest());
      Assert.eq("references via implementing object type", "a.U::g(),a.{T,U}::f()", eg.doImplementsTest());
      Assert.eq("reference via untyped object", "a.{T,U}::f()", eg.doUntypedTest());
    }
  }
}
