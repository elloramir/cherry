/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/SameNameDiffPackage.as

package A
{
  public class C
  {
    public function C()
    {
    }
  }
}

package B
{
  import A.*;
  public class C extends A.C
  {
    var _x = "FAILED";
    public function get x():*{ return _x; }
    public function C()
    {
      _x = "PASSED";
    }
  }
}

package {
  import cherry.test.Assert;
  import B.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var TESTER:C = new C();
      Assert.eq( "Same class name, different package name", "PASSED", TESTER.x );
    }
  }
}
