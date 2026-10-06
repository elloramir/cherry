/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/const/ConstVarAsClassProp.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  class myTestConst {

    public const num1 = 1;
    private const num2 = 2;

    function privatenum2():* {

      return num2;
    }
  }

  public class Main {
    public function Main() {
      var myConstObj = new myTestConst();
      Assert.eq( "const public property", 1, myConstObj.num1 );
      Assert.eq( "const private property", 2, myConstObj.privatenum2() );
    }
  }
}
