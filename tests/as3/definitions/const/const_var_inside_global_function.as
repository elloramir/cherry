/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/const/ConstVarInsideGlobalFunction.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  function const1Arg( arg1:*):* {

    const localVar = arg1;
    return localVar;
  }

  public class Main {
    public function Main() {
      Assert.eq( "Calling a global function which declares a local const variable", -1, const1Arg( -1 ));
    }
  }
}
