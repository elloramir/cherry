/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ClassDef/bug113887.as

package bug113887 {

  class A {
    static var obj : A = new A();
    var init : String = "no";
    function A() {
      init = "yes";
    }
    function wasInitialized() : String {
      return init;
    }
  }

  class B {
    static function createFoo() : B {
      return new B();
    }
    static var foo : B = B.createFoo();
    var init : String = "no";
    function B() {
      init = "yes";
    }
    function wasInitialized() : String {
      return init;
    }
  }

  public class BugTest {
    public function doBasicTest() : String {
      return A.obj.wasInitialized();
    }
    public function doFunctionTest() : String {
      return B.foo.wasInitialized();
    }
  }

}

package {
  import cherry.test.Assert;
  import bug113887.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var eg = new BugTest();
      Assert.eq("static initialization of class directly", "yes", eg.doBasicTest());
      Assert.eq("static initialization of class via method", "yes", eg.doFunctionTest());
    }
  }
}
