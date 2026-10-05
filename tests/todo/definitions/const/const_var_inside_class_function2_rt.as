/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/const/ConstVarInsideClassFunction2_rt.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  class myTestConst {

    const arg1, arg2;

    function myConstArgs( arg1:*, arg2:*):* {

      const arg3:*;
      arg3 = arg1 + arg2;
      arg3 = arg3 - 10;
      arg3 = arg3 * 10;
      arg3 = arg3 / 10;
      return arg3;
    }
  }

  public class Main {
    public function Main() {
      var thisError:String = "no error";
      var Obj = new myTestConst();
      try
      {
        Obj.myConstArgs( 20, 10 )
      }
      catch(err)
      {
        thisError = err.toString();
      }
      finally
      {
        Assert.eq("Initialize local const inside a class function after its initializer", "Illegal write to local const arg3", thisError);
      }
    }
  }
}
