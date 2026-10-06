/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/const/ConstAccessFromClass.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  class ConstClass {

    var myConstAdd = 20 + myConst;
  }

  const myConst:* = 50;
  var myObjConst:*;

  public class Main {
    public function Main() {
      var Obj = new ConstClass();
      myObjConst = Obj.myConstAdd;
      Assert.eq( "Testing the 'const' keywords access from an object of a class: var myConstAdd = 20 + myConst;", 70, myObjConst );
    }
  }
}
