/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/PackageShadowLocalVar.as

package p
{
  public var x:String = "package";
}

package {
  import cherry.test.Assert;
  import p.x;
  import cherry.test.Assert;

  function f():*
  {
    var p = { x : "local" }
    return p.x;
  }

  public class Main {
    public function Main() {
      Assert.eq("Package name shadow locally defined name", "package", f());
    }
  }
}
