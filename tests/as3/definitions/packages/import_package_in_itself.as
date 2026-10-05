/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/ImportPackageInItself.as

package foo {
  class Bar{
    public var t = "tea";
  }
}

package foo {
  import foo.*;

  public class testClass{
    public var bar = new Bar();
  }
}

package {
  import cherry.test.Assert;
  import foo.*;
  import cherry.test.Assert;

  var c:*;

  public class Main {
    public function Main() {
      c = new testClass();
      Assert.eq( "import package from within itself", "tea", c.bar.t);
    }
  }
}
