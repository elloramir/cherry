/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/const/ConstVarInsideGlobalFunction3.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  function const1Arg( arg1:*):* {

    const localVar = arg1;
    return localVar;
  }

  public class Main {
    public function Main() {
      const myConstVar:Number = -10;
      Assert.eq("Initialize global function local const with global const", -10, const1Arg( myConstVar ));
    }
  }
}
