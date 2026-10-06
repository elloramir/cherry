/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/ImportOutsidePackage.as

package test{
  public var a = 'PASSED';
  public function f():* {
    var g = "g";
    return g;
  }
}

package test2{
  public function g():* {
    var h = "h";
    return h;
  }
  public var b = "hello";
}

package {
  import cherry.test.Assert;
  import test.*;
  import cherry.test.Assert;
  var b:*;

  class C {
    import test2.*;
    public function returnB():* {
      return b;
    }
  }

  public class Main {
    public function Main() {
      var d = a;
      Assert.eq( "import outside of package, variable", "PASSED",d );
      Assert.eq( "import outside of package, function", "g", f());
      var c = new C();
      Assert.eq( "import outside of package, inside class", "hello", c.returnB());
    }
  }
}
