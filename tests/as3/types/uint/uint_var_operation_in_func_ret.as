/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Types/Uint/UintVarOperationInFuncRet.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  function UintArgs(n1:uint , n2:uint):uint {

    return ((((n1 + n2) - 10) * 10) / 10);

  }

  public class Main {
    public function Main() {
      Assert.eq( "Calling function with 1 uint argument", 20 , UintArgs(20,10) );
    }
  }
}
