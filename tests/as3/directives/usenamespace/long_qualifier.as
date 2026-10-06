/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/usenamespace/longQualifier.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  namespace T1;
  class nsTest
  {
    T1 function get x ():* { return 10;}
    public function get x ():* {return 0;}
  }
  namespace get;
  class Get
  {
    get function get get ():* { return "get"; }
  }

  public class Main {
    public function Main() {
      var myTest = new nsTest;
      var someVar = myTest.T1::x;
      Assert.eq( "ns within a class", 10, someVar );
      var g = new Get;
      var myGet = g.get::get;
      Assert.eq( "ns within a class - get keyword", "get", myGet );
    }
  }
}
