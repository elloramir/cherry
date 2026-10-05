/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Ext/AccStatPropSubClassInit.as

package StaticProperty {

  class BaseClass {
    static var x:String = "BaseClass.x";
  }

  public class AccStatPropSubClassInit extends BaseClass {
    public var aVar : String = BaseClass.x;
    public static var aStat : String = BaseClass.x;

    public var aVar2 : String = x;
    public static var aStat2 : String = x;
  }
}

package {
  import cherry.test.Assert;
  import StaticProperty.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      Assert.eq( "*** Check the static property of the sub class ***", 1, 1 );
      Assert.eq( "AccStatPropSubClassInit.aStat", "BaseClass.x", AccStatPropSubClassInit.aStat );
      Assert.eq( "AccStatPropSubClassInit.aStat2", "BaseClass.x", AccStatPropSubClassInit.aStat2 );
      var obj = new AccStatPropSubClassInit();
      Assert.eq( "*** Check the property of the sub class ***", 1, 1 );
      Assert.eq( "obj.aVar", "BaseClass.x", obj.aVar );
      Assert.eq( "obj.aVar2", "BaseClass.x", obj.aVar2 );
    }
  }
}
