/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/PackageWithOverride.as

package P
{
  class A
  {
    public function f():* { return "original f"}
  }
}

package P
{
  public class B extends A
  {
    override public function f():* { return "override f"}
  }
}

package {
  import cherry.test.Assert;
  import P.*;
  import cherry.test.Assert;

  var b:*;

  public class Main {
    public function Main() {
      b = new B();
      Assert.eq("Overriding function within the same package", "override f", b.f());
    }
  }
}
