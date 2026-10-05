/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/const/ConstVarInsideClassFunction.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  class myClass {
    function constMultiArgs(arg1:*, arg2:*, arg3:*):* {
      const localVar = arg1 + arg2 + arg3;
      return localVar;
    }
  }

  public class Main {
    public function Main() {
      var myVar:Number = -20;
      var myObj = new myClass();
      Assert.eq( "Calling a class function which declares a local const variable", 20 , myObj.constMultiArgs( 10, myVar, 30) );
    }
  }
}
