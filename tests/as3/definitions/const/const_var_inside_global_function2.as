/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/const/ConstVarInsideGlobalFunction2.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  function constMultiArgs( arg1:*, arg2:*, arg3:*):* {

    const localVar = arg1 + arg2 + arg3;
    return localVar;

  }

  public class Main {
    public function Main() {
      constMultiArgs( 10, -20, 30 );
      Assert.eq( "Calling a global multi-arg function which declares a local const variable", 20, constMultiArgs( 10, -20, 30 ));
    }
  }
}
