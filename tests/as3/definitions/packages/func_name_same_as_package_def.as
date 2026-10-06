/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/FuncNameSameAsPackageDef.as

package A {}

package B {

}

package {
  import cherry.test.Assert;
  import A;
  import B;
  import cherry.test.Assert;

  class B {
    function tada():* {
      return 'class A';
    }

  }
  function A() { return 'A'}

  var b:*;

  public class Main {
    public function Main() {
      Assert.eq( "Function has same name as package", "A", A() );
      b = new B();
      Assert.eq( "Class has same name as package", "class A", b.tada());
    }
  }
}
