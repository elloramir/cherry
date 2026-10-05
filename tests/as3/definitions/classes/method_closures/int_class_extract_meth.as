/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/MethodClosures/IntClassExtractMeth.as

package ExtractMethPackage {
  internal class InternalClass {
    var x:String = "here";
    static var xStat = "i'm here";

    public function pubGetX():String {
      return this.x;
    }

    public static function statGetX():String {
      return xStat;
    }

  }
}

package ExtractMethPackage {
  public class IntClassExtracMeth extends InternalClass {}
}

package {
  import cherry.test.Assert;
  import ExtractMethPackage.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj:IntClassExtracMeth = new IntClassExtracMeth();
      var mc : Function = obj.pubGetX;
      Assert.eq( "*** extract a public function from an internal class", 1, 1 );
      Assert.eq( "obj.pubGetX() == mc()", obj.pubGetX(), mc() );
    }
  }
}
