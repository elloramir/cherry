/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/MethodClosures/GetMCFromOverRideMethod.as

package MCPackage {
  public class BaseClass {
    public function addition(i:int, x:int) : int {
      return i + x;
    }
  }
}

package MCPackage {
  public class GetMCFromOverRideMethod extends BaseClass {
    override public function addition(i:int, x:int) : int {
      return i + x - 1;
    }
  }
}

package {
  import cherry.test.Assert;
  import MCPackage.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var base:BaseClass = new BaseClass();
      var obj:GetMCFromOverRideMethod = new GetMCFromOverRideMethod();
      Assert.eq( "*** Make sure that we can access the method ***", 1, 1 );
      Assert.eq( "base.addition(1, 3)", 4, base.addition(1, 3) );
      Assert.eq( "obj.addition(1, 3)", 3, obj.addition(1, 3) );
      var mc : Function = obj.addition;
      Assert.eq( "*** Get the method closure and compare to original ***", 1, 1 );
      Assert.eq( "obj.addition(2, 3) == mc(2, 3)", obj.addition(2, 3), mc(2, 3) );
    }
  }
}
