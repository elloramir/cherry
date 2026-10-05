/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/const/StaticConstInDerivedClass.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  class Test {

    static const NAME:String = "name";

  }
  class SubTest extends Test {
  }

  public class Main {
    public function Main() {
      Assert.eq("static const in class", undefined, SubTest.NAME);
    }
  }
}
