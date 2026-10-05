/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/const/ConstVarInsideGlobalFunction5_rt.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  function myConstArgs( arg1:*):* {

    const n2:*;
    n2 = -( arg1 / 30 );
    return n2;
  }

  public class Main {
    public function Main() {
      var thisError:String = "no error";
      try
      {
        myConstArgs( 10 );
      }
      catch(err)
      {
        thisError = err.toString();
      }
      finally
      {
        Assert.eq("Initialize a local const inside a function after its initializer", "Illegal write to local const n2", thisError);
      }
    }
  }
}
