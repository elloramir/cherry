/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/MethodClosures/PubClassExtractMeth.as

package ExtractMethPackage {
  public class PubClassExtractMeth {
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

package {
  import cherry.test.Assert;
  import ExtractMethPackage.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj:PubClassExtractMeth = new PubClassExtractMeth();
      var mc : Function = obj.pubGetX;
      Assert.eq( "*** extract a public function from a public class", 1, 1 );
      Assert.eq( "obj.pubGetX() == mc()", obj.pubGetX(), mc() );
      var mc2 : Function = PubClassExtractMeth.statGetX;
      Assert.eq( "*** extract a static function from a public class", 1, 1 );
      Assert.eq( "PubClassExtractMeth.statGetX() == mc2()", PubClassExtractMeth.statGetX(), mc2() );
    }
  }
}
