/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/const/ConstInsideClass.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  class MyConstClass {

    const myVar = 10;
  }

  public class Main {
    public function Main() {
      var Obj = new MyConstClass();
      Assert.eq("class MyConstClass { const myVar = 10; }; var Obj = new MyConstClass(); Obj.myVar;", 10, Obj.myVar );
    }
  }
}
