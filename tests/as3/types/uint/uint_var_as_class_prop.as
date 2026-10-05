/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Types/Uint/UintVarAsClassProp.as

package UintVarAsClassProp{

  public class testuint {
    public var num1:uint = 1;
  }

}

package {
  import cherry.test.Assert;
  import UintVarAsClassProp.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new testuint();
      Assert.eq( "Uint public property", 1, obj.num1 );
    }
  }
}
