/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/MethodClosures/GetMCFromNamespace.as

package MCPackage {
  public namespace ns1;

  public class GetMCFromNamespace {
    var x:int = 12;

    ns1 function getX() : int {
      return this.x;
    }
  }
}

package {
  import cherry.test.Assert;
  import MCPackage.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj:GetMCFromNamespace = new GetMCFromNamespace();
      use namespace ns1;
      Assert.eq( "*** Make sure that we can access the method ***", 1, 1 );
      Assert.eq( "obj.getX()", 12, obj.getX() );
      var mc : Function = obj.getX;
      Assert.eq( "*** Get the method closure and compare to original ***", 1, 1 );
      Assert.eq( "obj.getX() == mc()", obj.getX(), mc() );
    }
  }
}
