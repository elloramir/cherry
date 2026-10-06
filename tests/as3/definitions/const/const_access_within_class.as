/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/const/ConstAccessWithinClass.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  class ConstClass {

    const myConst = 10;
  }

  var myObjConst:*;

  public class Main {
    public function Main() {
      var Obj = new ConstClass();
      myObjConst = Obj.myConst;
      Assert.eq( "Testing the 'const' keywords access from an object of a class: const myConst = 10;", 10, myObjConst );
    }
  }
}
